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

## v4.3 floating point and printf
printf actually formats: %d %ld %u %lu %x %c %s %f %g %e with
flags, width and precision (Claude REQ-00014785/14805 fault 1).
IEEE binary rounding: double 53-bit, float 24-bit, applied on
conversion and division; 0.1 ten times prints
0.99999999999999989 at %.17g exactly as native; float 0.1f
prints 0.10000000149011612 exactly as native. Floating division
by zero yields inf/nan (not UB); sqrt of negative yields nan.
Native prints -nan where we print nan: sign of nan not modelled.

## v4.4 Claude defect list
Char stored as numeric code (cout prints the character, cast
prints the code; char v=0 is 0 not "0"); copy constructor called
on copy-initialisation with ctor selection by argument type;
non-virtual method through base pointer uses static type, virtual
still dispatches dynamically; base destructor runs after derived;
i = i++ + 1 defined (C++17 assignment sequencing). Verified
byte-identical to native g++ on Claude's combined program.

## v4.5 Refused-but-right list
Default arguments, const class type, range-for over map with
pair first/second, mutable lambdas with persistent capture state,
non-type template parameters, operator= invocation. Combined
assert prints assign50.

## v4.6 Bench session recording
recordSession(source, input, overrides) runs C++ straight from
source in one pass and returns snapshots (step, line, function,
every live variable with type/value/last writer), the write
ledger now carrying source line, and a read ledger (step, line,
name, value). Overrides keyed "step:name" change a variable by
hand partway through the run, recorded in the write ledger.
session_demo.rex shows all of it; override at the cout step
turns output 2 into 41. No compiler anywhere.

## v4.7 Dangling reference and happens-before
Returning a reference to a block local is refused as dangling
(reference to global and value return still work). Race report
now uses happens-before intervals [CREATE, JOIN] recorded in the
ledger: sequential create/join thread pairs writing one location
are ordered (0 races), overlapping threads race (1). This closes
ChatGPT's triad-kit caveat that raceReport was write-only.

## v4.8 Ranges views
views::take/drop/reverse/enumerate in pipelines, views::iota,
structured bindings in range-for. Combined assert prints 36.

## v4.9 Cornerman Bench request REQ-00014901
Clean stop runTo(source, step) returning status stopped with
step/line/snapshots, distinct from refusal; snapshots carry
function, name, type, value, initialized, object fields; write
ledger lines; injectAllocationFailure(n): new n throws
bad_alloc (catchable), malloc n returns null; overrides
step:function:name refused by name if function/variable not live
or value does not fit, ledger category EXTERNAL writer outside;
refusals structured status/code/line/sentence. bench_check.rex:
class+vector+exception program, every step stopped twice from
last to first, serialized line/variables/writeLedger identical,
0 mismatches.

## v5.0 Modern library surface
string contains/starts_with/ends_with, map contains, std::erase
on vector, std::gcd/lcm. Combined assert prints 112612.

## v6.0 Big library delivery
Twenty-program battery, all gaps closed in one batch: string
append/insert/erase/push_back/pop_back/clear; real iterators
(begin/end, arithmetic, deref) with vector insert/erase/fill/
clear/resize; map insert({k,v})/at; set/unordered_set contains;
atomic load/store/fetch_add/exchange; shared_ptr use_count;
holds_alternative; array fill; bitset set/reset/flip/test;
complex real/imag; list; std::find/clamp/midpoint; initializer
list call arguments; algorithms over iterator ranges with sort
in place. Combined program byte-identical to native g++:
>hi! 23 42 13 242 1 7 3 5 4 1 6 18 10

## v7.0 Cold freeze and journal state
freezeSession serializes a recorded run under schema
rexxmas-cpp-freeze/1 (status, steps, output hex, snapshots with
variables, write and read ledgers) with a SHA-256 digest computed
in ooRexx (verified against the abc/empty test vectors and
sha256sum). thawSession refuses missing digest, unknown schema,
or any alteration. stateAt(session, step) returns the journal
snapshot for exact rewind display. freeze_demo.rex shows an
altered freeze refused. Note the honest limit Claude named for
Objective-C applies here too: showing any step is instant from
the journal, running on after a changed value replays from
source, because position lives partly in ooRexx's call stack.

## v8.0 Traits, aggregates, streams
Type traits is_integral_v/is_floating_point_v/is_pointer_v/
is_same_v/is_void_v/is_class_v; structured bindings from pair;
aggregate construction S{...} and pair<int,int>{...}; local
enum class; stringstream extraction; string begin/end with
std::reverse; count_if; snprintf into char buffer; hex/dec
manipulators; void lambda missing-return no longer refused.
Twenty-program battery all passing.

## v8.1 Journal timing
Measured on a 21,004-step recorded run: recording 4.0 s
(~5,300 steps/s with full snapshots). Freeze SHA-256 in pure
ooRexx is the slow part at scale (about 6 s per 100 KB even
with string bitwise ops); estate crypto.cls is the right
accelerator when available, per the 21 Dec lesson. Objective-C
v0.4 (Claude) reports step-back under a millisecond and
recording ~2,000 steps/s, 4 MB per 1,000 steps.

## v9.0 Exceptions and everyday C++
std::runtime_error/logic_error/out_of_range/invalid_argument
with what() caught as const std::exception&; set range-for
sorted; using namespace inside functions; stod/stof/stol/stoll;
string push_back(char). Twenty-program battery all passing.

## v10.0 Comparators and indexing
std::greater/std::less comparators in sort, std::swap,
string operator[] with bounds refusal, variant index().
Twenty-program battery all passing.

## v10.1 Crypto digest, Foreign Runtime
The hand-rolled ooRexx SHA-256 is removed. Freeze digests
delegate to estate crypto.cls (.SHA256, oorexx_crypto_v0.8.7),
which uses the Foreign Runtime accelerator when the host has
installed it and crypto.cls's native fallback otherwise.
digestProviderReport() reports engine and whether the
accelerator switch is installed. integration.json puts crypto,
runtime_reference and foreign_runtime on REXX_PATH with
require_entries and the native libraries on LD_LIBRARY_PATH,
same shape as event_continuation dev11. No package-local
SHA-256, no silent substitute: if crypto.cls cannot load,
the interpreter cannot load.

## v11.0 Bench seven points (Claude REQ-00015039)
printf %x lower-case; local object destroyed when a called
function throws (unwind through execBlock); default arguments
on methods; snapshots carry every live function's variables
(frame scopes plus active block scopes, keyed function:name,
outermost first); override values range-checked against int/
short/unsigned and refused by name; vector values show
contents [1 2 3]; refusal codes name the kind (UB_DIVISION,
OUT_OF_BOUNDS, UNINITIALIZED, NULL_POINTER, DANGLING,
UB_OVERFLOW, OVERRIDE_REFUSED, PARSE, LIMIT_STEPS, TAINT).
Caller-chosen freeze digester (REQ-00015027): engine~digester
object with hash(bytes), or "none" for a freeze that says it
has no digest; default estate crypto .SHA256, only inside
freeze/thaw/digestProviderReport so the source loads in a
muMI without crypto. Engine reusable across recordSession
calls (state reset per run).

## v11.1 Recursion frames
Snapshots carry frames: list of live calls outermost first,
each function/depth/variables, so recursive calls no longer
overwrite each other under function:name keys. f(3) down to
f(0) shows n=3,2,1,0 in four frames. variables map kept for
compatibility.

## v12.0 Everyday battery five
String replace, setfill, operator++ prefix/postfix on objects,
span construction, source_location function_name, format
width specs. Twenty-program battery all passing.

## v13.0 Everyday battery six
rfind/find with start, boolalpha, left/right alignment,
nested vectors, map init-list/count/insert pair, unique_ptr
array new int[n]{...}, getline, numeric_limits::max,
reserve/capacity. Twenty-program battery all passing.

## v14.0 Everyday battery seven
Reverse iterators in sort, max/min initializer lists,
operator+= and compound operators, iterator difference,
log/log10/exp. Twenty-program battery all passing.

## v15.0 Claude accuracy list (REQ-00015071)
Ternary common type (signed/unsigned, ulong, function,
nested, callback call); sizeof unevaluated operand, string
literal, deref null, matrix row, array type; signed char
cast; function-pointer array; const group declaration.
Pointer values display target or null; frames carry object
fields.

## v16.0 C corpus v0.8
Function-pointer array member/parameter/sizeof; const
assignment/increment/cast-away refused. Against ChatGPT C
v0.8 corpus: 164/165 RETURN (conditional_short_promotion
C++ gives 2, C manifest 4), 75/75 REFUSE.

## v17.0 Everyday battery eight (held, not submitted)
max/min_element, pure virtual, string index assignment,
nullptr truthiness, numeric-looking strings preserved.
Twenty-program battery all passing.

## v18.0 Everyday battery nine (held)
stringstream construction and getline delimiter, vector/string
at throws catchable out_of_range, string front/back, setprecision.
Twenty-program battery all passing.

## v19.0 Claude accuracy round two (held)
Negative char recording, unsequenced false refusals cleared
(if/switch/ternary/cout sequencing), unsigned unary/binary/
shift/bitwise/modulo promotion, size_t arithmetic, map key
order, *this reference return, float default format, int z{},
sizeof without brackets, string(n,c), transform on string,
rotate, uppercase, sort by operator<, vector of aggregates,
map of vectors. Battery ten all passing.

## v20.0 Destructor and ownership (held)
delete runs actual destructor chain, shared_ptr refcount with
destructor at last reset, fixed rounding half-to-even, overload
selection by argument type.

## v21.0 Not-taken list (held)
::global, 0b literals, throw; rethrow, string::npos/compare,
set begin/end, vector(n,v) as value, ternary lvalue, char
containers, sizeof unevaluated assignment, *p++ sequencing,
lambda init captures. Battery eleven all passing.

## v22.0 Random witness and battery twelve (held)
60 random mixed-type expression programs against g++: 60/60
agree. partial_sort, hypot, vector of pairs. Battery twelve
all passing.

## v23.0 Gate causes round one (held)
Destructor reverse order, char literal type, double six
significant digits, namespace variables qualified, ceil/floor/
round/fabs/isalpha/isdigit/toupper/tolower, return aggregate.
Battery thirteen all passing.

## v24.0 Gate causes round two (held)
Copy constructor on by-value parameter with parameter
destructor, reference aliasing, swap through cells, set numeric
order, long conversion wrap. Gate smallest programs passing.

## v25.0 Gate v24 causes (held)
Octal manipulator, pair sort, namespace function lookup,
unsigned short, small-integer promotion, to_string double,
base-constructor init, slicing fields, smart-pointer scope
destructors, qualified base method, 64-bit bitwise.

## v26.0 Gate BROKE/FALSE_UB round (held)
ostringstream/istringstream, scientific, unique, stack empty,
set rbegin/find, map find, static method, iterator/pointer
increment, array padding, reference alias expiry, vector of
aggregates, char range-for writeback, pair comparison,
lambda as function pointer.

## v27.0 Claude six edits REQ-00015301
Numeric digits 40, size_t 64-bit, 64-bit shift width, C++20
negative left shift defined (corpus shift_negative.c now
RETURN -2, right for C++, other than C; not mended back),
int-only INT_MIN/-1. Plus move clears source, fixed rounding,
virtual dispatch in destructor. Stale v11.0 root file removed
from package.

## v28.0 NOT_THERE round (held, not submitted)
Enum underlying type, exception base, friend/explicit/default
ctor, function assign, vector of vectors, nested index, multi
declarator ctor, default params, weak_ptr, value init,
const char* pointer, call lvalue reference return, bitfields.

## v29.0 more NOT_THERE (submit at Tom word)
Inheriting constructors, recursive std::function lambda,
free operator<<, erase-remove, class template Arr<T,N>,
istringstream extraction chain. Template specialisation
recursion still not working, iterator invalidation still
answered.

## v30.0 template recursion and iterator invalidation
template<> specialisation F<0>, F<N-1> recursion (120),
push_back invalidates outstanding iterators, deref refused.

## v32.0 merge of two lines of work on v31.0 (24 Dec 2026)

- Architecture: Tom Dyer.
- Interpreter up to v31.0: Muse. Muse is resting; the lane is held for Muse.
- Candidate on v31.0: Claude (Opus 5.6), lane rexxmas-objc.
- Merge, v32.0 additions, tests/ and this section: Claude (Fable 5.2).
- Gate (oorexx_rexxmas_cpp_gate v0.1-dev1) and witness (oorexx_rexxmas_witness v0.4): Claude (Opus 5.6).

Two chats mended v31.0 at the same time. Both were measured on the same
1,500 new gate programs (patterns only, seeds 91000000 on):

| on v31.0 | agree | wrong | broke | false UB | not there |
|---|---|---|---|---|---|
| v31.0 | 1047 | 164 | 94 | 37 | 158 |
| candidate, Claude (Opus 5.6) | 1368 | 0 | 0 | 16 | 116 |
| Fable's own line | 1499 | 1 | 0 | 0 | 0 |

Of the candidate's 40 whole programs the candidate agrees on 28 and
has 1 wrong; Fable's line agrees on 10, has 7 wrong and answers 3 that
are undefined (v31.0: 2). Fable's line also got two kept cases wrong
that v31.0 had right (virtual calls in a constructor). So the candidate is the base of v32.0: it is the wider
one and it has no wrong answer. Fable's line is not in v32.0 as code.
What it had and the candidate had not was written again on the
candidate:

1. Function templates: T is the type of the call. `mx<int>(1,1.9)` is 1.
2. Class templates: inside a member function T is the type of the
   object. `T x = d.back(); d.pop_back(); return x;` is a copy.
3. `template<> const char* name<int>(int)` is an overload for int.
4. Members with braces: `P p{2,6}; int x{5}; int y{};`. `int e[3]{};`.
5. `1'000`. `(a + ... + 0)`.
6. `E e(4); throw e;` throws a copy. It was refused as expired.
7. After a catch the call depth is that of the try again.
8. C++17: in `b += (b = 4)` the right side is done first. It was
   refused as unsequenced.
9. `a < b < c` is two comparisons. It was a parse error from v31.0 on.
10. `struct E:runtime_error` under `using namespace std` keeps what().
    priority_queue has empty().
11. Every class answers module_version and module_lastChanged.
12. SHA-256 for freeze and thaw goes through the Foreign Runtime.

### Measured, v32.0

| test | v31.0 | v32.0 |
|---|---|---|
| 60 asserts | 60 | 60 |
| gate mix, 2,000 new programs (seeds 93000000 on): agree | 1446 | 1891 |
| the same: named refusal of undefined behaviour | 94 | 94 |
| the same: WRONG / MISSED / BROKE | 167 / 0 / 102 | 0 / 0 / 0 |
| the same: not there | 143 | 0 |
| the same: right program refused as undefined | 48 | 15 |
| gate mix, 1,000 more (seeds 94000000 on): agree / named / refused as undefined | not run | 952 / 39 / 9 |
| 148 kept cases of the witness: agree / named / wrong | 135 / 6 / 1 | 141 / 6 / 0 |
| 40 whole programs of the candidate: agree / named / wrong / missed | 7 / 2 / 8 / 2 | 29 / 4 / 1 / 0 |

All 24 programs "refused as undefined" hold a constant at the limit of
int and are refused as signed overflow. The author of the gate has
said that this case is a fault of the gate (g++ works the constant out
before its check sees it). Fable did not prove each of the 24.

These runs were made with tests/localgate.rex: the gate's own
GtPatterns and GtJudge, the same mix as gate.rex, g++ 13.3 and clang++,
ooRexx 5.3.0 built from the GitHub mirror. They are not the official
gate run. The Bench chat's gate.rex is.

### Crypto, tested with the estate's packages

The repository's oorexx_crypto_v0.8.7, runtime_reference_v0.4 and
oorexx_foreign_runtime_v0.22.6 were used, as integration.json names
them. Up to v31.0 the interpreter called .SHA256 without installing
the Foreign Runtime provider, so a freeze was hashed by the pure
ooRexx fallover unless the caller had installed the provider. v32.0
installs it once, on the first digest (ensureCryptoProvider). When it
cannot be installed the pure classes are used and
digestProviderReport gives the reason under falloverReason.
tests/crypto_check.rex fails on the fallover: known answer for abc,
1 MiB in 0.011 s, freeze and thaw, altered freeze refused.

Boston Crab v0.80's pitfall lint finds nothing in the five ooRexx
files of v32.0.

### Not tested here

- The corpus and the Bench chat's 220 checks. This was my mistake: both
  could have been run, and v33.0 fails three programs of the corpus.
  See v34.0.
- Tom's ooRexx 5.3.0 r13196. The runs were on 5.3.0 from the GitHub
  mirror. No CATCH or FINALLY is used. Boston Crab v0.80's pitfall
  lint finds nothing in CppInterpreter.cls.

### Tests in the package

    sh run_tests.sh

runs test_cpp.rex (60 asserts), 24 gate cases, 97 small cases, 40 and
114 whole programs and tests/crypto_check.rex. tests/patterns holds
programs with choices, in the gate's format, for temporaries, moves,
members, throwing, order and overloads.

## v34.0 the C corpus back, byte-true memory, and the everyday library (25 Dec 2026)

- Architecture: Tom Dyer.
- Interpreter up to v31.0: Muse. The lane is held for Muse.
- Candidate on v31.0: Claude (Opus 5.6). v32.0: Claude (Fable 5.2).
- v33.0, v34.0, their tests and this section: Claude (Opus 5.6).

### v33.0 was worse than v32.0 on three C programs

The Bench chat found it (REQ-00015419): uint_wrap.c gave a wrong answer
without a word, struct_array.c and fn_heap.c were refused. v33.0's
section said that the C corpus could not be run here. That was not so:
it lies in packages/oorexx_rexxmas_c_interpreter_v0.8/shared. All three
are right in v34.0. run_tests.sh now runs the 240 programs of the
corpus. uint_wrap.c was wrong only inside the Bench, which drops
`::options`; now each method sets `numeric digits 40` itself.

### Wrong and silent in v33.0, right or refused by name in v34.0

1. A static member of a class was one variable per object.
2. In-class initialisers ran before the constructors of the base.
3. Overloads: f(T&) was taken for a const object or a temporary, for
   strings, containers and numbers. `g(const T&)` before `g(T&)` won.
4. memset, memcpy and memmove moved whole values: memset(a, 1, n) gave
   ints of 1, and a double copied into an unsigned long stayed 1.5.
   They, memcmp, std::bit_cast and unions now work on bytes.
5. sprintf printed. snprintf did not stop at the size it was given.
   A write through std::string::data() was lost.
6. == and < of two sets or two maps answered by identity.
7. A partial specialisation of a class template was passed over and the
   general one was used. It is now REFUSED by name.
8. Conversions inside containers: vector<double> from ints,
   map<int,double>::insert({1, 2}), stack<double>::push(1).
9. `*p++ = x`, swap(v[i++], w) and f(1)(2) did a part twice.
10. variant::index() was always 0; static_cast to an enum gave a char;
    std::exchange(p, nullptr) left p not equal to nullptr.
11. Pointers and iterators into a list, deque or map moved to another
    element after an insert or erase before them.
12. The default argument of a virtual function came from the wrong class.

### New

- Several base classes, base template arguments (CRTP), inherited
  constructors, concepts and requires, enable_if, decltype(auto),
  conversion operators, member pointers, <=>, namespaces with aliases,
  functions found beside the types of their arguments, function try
  blocks, exception_ptr, std::uncaught_exceptions, raw strings,
  `typedef struct {..} A, *B;`.
- std::ranges algorithms with projections. Algorithms over iterators
  that the program defines itself.
- list with splice, merge and sort; streams with their own state; most
  members of map, set, string, optional, variant, tuple and bitset;
  bind, apply, atomics, locks, async; <climits>, <cfloat>, <cstdint>
  limits; stderr, puts, fprintf.
- cpp.rex writes std::cerr to standard error.

### Measured

Judges: g++ 13.3 with the address and undefined sanitizers, and clang++.

| test | v33.0 | v34.0 |
|---|---|---|
| C corpus, 240 programs: as the manifest says | 236 | 238; the other 2 differ on purpose |
| the Bench chat's 220 checks, run here | 219 | 220 |
| 310 small cases made for v34.0: right | 96 | 310 |
| the same: wrong and silent | 41 | 0 |
| the same: refused or did not end | 173 | 0 |
| gate mix, 1,200 new programs, seed from the clock | not run | 1200 agree |
| tests/patterns, 600 new programs (seed 75000) | not run | 600 agree |
| 21 programs with undefined behaviour: refused | 21 | 21 |
| 148 cases of the witness: agree / named / refused | not run | 141 / 6 / 1 |

The 310 cases were made from faults that were found, so the column for
v33.0 is not a rate. The gate run is this package's own driver, not an
official gate run. shift_negative.c and conditional_short_promotion.c
are the 2 of the corpus: there C++ and C are not the same.

run_tests.sh takes about 6 minutes; one program of the corpus loops
until the step limit and takes 4 of them.

First run of each batch of whole programs, before anything was mended
for it. This is the number that says what to expect of a new program:

| batch | programs | v33.0 right | v34.0 as it then was, right |
|---|---|---|---|
| blind34 | 20 | 5 | 6 |
| blind34b | 16 | 1 | 5 |
| blind34c | 12 | 5 | 5 |
| blind34d | 8 | 1 | 3 |
| blind34e | 5 | 2 | 4 |
| blind34f | 10 | 3 | 6 |
| blind34g | 12 | 3 | 8 |
| blind34h | 10 | 2 | 3 |

In the last two batches 11 of 22 ran at once, and the other 11 were
refused by name or stopped with an ooRexx error. None gave a wrong
answer. In all eight batches one did (blind34, a NUL in what()).
So expect about half of new 30 to 40 line programs to run. The probes
made around those batches did find silent faults, items 3 to 7 above,
so there will be more. The authors of the batches and of the interpreter
are the same; the Bench chat's private set is the better judge.

### Changed on purpose

- Plain strcpy is still refused as unbounded; std::strcpy is checked
  against the size of the array.
- An exception that leaves main reads `CPP_THROW std::xxx (text) left
  main()`.

### Open (tests/open, and others)

All refused by name:

- partial specialisation of a class template (blind34h_policy) - first
- std::chrono durations and 250ms (blind34h_scheduler)
- from_chars, to_chars, strtok (blind34h_csv, blind34h_cstyle)
- unions and structs without a name inside a class
- packs of values as template parameters, user-defined literals,
  multimap and multiset, throw_with_nested, alignas with raw storage
- virtual base classes, `int (&r)[3]`, requires-expressions,
  unordered_map with keys of a class

The order in which an unordered container is walked is not that of
libstdc++.

Not run here: Tom's ooRexx 5.3.0 r13196. The runs were on 5.3.0 from the
GitHub mirror; the build host runs its own.

## v35.0 class templates by instance, the order of hash tables, and copies that are copies (25 Dec 2026)

- Architecture: Tom Dyer.
- Interpreter up to v31.0: Muse. The lane is held for Muse.
- v32.0: Claude (Fable 5.2), on a candidate of Claude (Opus 5.6).
- v33.0, v34.0, v35.0, their tests and this section: Claude (Opus 5.6).

### Wrong and silent in v34.0, right or refused by name in v35.0

1. A full specialisation of a class template was passed over when an
   object of it was made: `P<int*> p; p.f()` ran the general template.
   v34.0's section said only that partial ones were refused.
2. A copy of a vector of vectors of objects, or of a map of objects, did
   not call the copy constructor. Members of type variant, optional and
   map were shared between an object and its copy.
3. A map or set that was moved from stayed full.
4. A set or map with a comparison of its own took keys for different that
   the comparison calls the same: `set<int, Mod10>{1, 11}` had two.
5. `m.insert({k, v})` and `v.push_back({k, v})` made fewer copies and
   moves than the language does; a pair did not end its second half.
6. A visit or call with several overloads took one that did not fit:
   `f(const Y&)` before the exact `f(const X&)`, and in `overloaded{..}`
   with two variants a general lambda before the exact one.
7. `std::get_if<T>` in a member template left its T for the next call,
   which then looked for the wrong type.
8. std::exchange(s, {}) left s as it was; an empty `{}` given for a
   std::function was `true`; emplace_front(2, 'd') on a list of strings
   gave the text "[2 d]".
9. The copies of a map of shared_ptr were not counted by use_count().

### New

- Class templates are made for each list of arguments, from their tokens:
  full and partial specialisation, void_t and enable_if choices, packs
  and packs of values, recursion, `P<..>::type`, members written outside,
  std::hash for a class of the program. A template that is used with its
  arguments left out goes the old way.
- Unordered containers are walked in the order that libstdc++ has:
  bucket growth, hash of strings, reserve and rehash. 195 of 195 random
  programs agree with g++.
- std::chrono durations, literals and casts; sleep_for moves a clock of
  steps. from_chars, to_chars, strtok, errc. User-defined literals.
- Ordered containers and priority_queue with a lambda, a functor with a
  state, a function pointer or a std::function as the comparison.
- `std::vector v{1, 2}` and the other containers without their arguments;
  containers made inside an expression; alias templates; `Q(3)` where Q
  is an alias; deduction guides that say what a constructor says.
- Two classes may each have a Node or an iterator inside.
- decltype in a return type, trailing requires, requires-expressions,
  static members seen by friends, deduction through a base class.
- multimap, multiset, std::quoted, setstate, operator>> for an enum,
  a bit of a bitset as a place, unions and structs without a name inside
  a class, attributes anywhere, make_unique<T[]>, emplace from any
  arguments, operator<< of the program for a variant or a container.

### Measured

Judge: g++ 13.3 with the address and undefined sanitizers.

| test | v34.0 | v35.0 |
|---|---|---|
| C corpus, 240 programs: as the manifest says | 238 | 238; the other 2 differ on purpose |
| the Bench chat's 220 checks (dev4), run here | 220 | 220 |
| its 230 checks (dev5): v34.0 by the Bench chat, v35.0 here | 230 | 230 |
| 259 small cases made for v35.0: right | 77 | 259 |
| the same: wrong and silent | 18 | 0 |
| the same: refused | 164 | 0 |
| gate mix, 1,200 new programs, seed from the clock | 1200 | 1200 agree |
| tests/patterns, 600 new programs (seed 76000) | 600 (seed 75000) | 600 agree |
| 21 programs with undefined behaviour: refused | 21 | 21 |

The 259 cases were made from faults that were found, so the column for
v34.0 is not a rate. The gate run is this package's own driver, not an
official gate run.

First run of each batch of whole programs, before anything was mended
for it:

| batch | programs | v34.0 right / wrong | v35.0 as it then was, right / wrong |
|---|---|---|---|
| blind35 | 14 | 4 / 2 | 6 / 1 |
| blind35b | 14 | 4 / 0 | 7 / 0 |
| blind35c | 14 | 5 / 1 | 7 / 1 |
| blind35d | 12 | 5 / 0 | 6 / 1 |

All others were refused. So a new program of 20 to 40 dense lines still
has about an even chance to run at once, and in 3 of 54 the answer was
wrong without a word. Those three were: the text of a wrapped line, the
number of copies that insert makes, and emplace of a string from a count
and a char. In blind35d one more program threw an exception that it
should not have thrown (item 7). 52 of the 54 agree now. The author of
the batches and of the interpreter is the same; the Bench chat's private
set is the better judge.

run_tests.sh takes about 6 minutes; 4 of them are one program of the
corpus that loops until the step limit.

### Open (tests/open, and others)

All refused:

- long double, save in simple literal operators (bank_ops)
- the element type of an iterator as a template argument (iter_chunks)
- alignas with raw storage, throw_with_nested (blind34d_alloc, _excpt)
- deduction guides that say more than a constructor
- specialisations for a const type or a function type
- the same member name in a base and a derived class
- packs of values in function templates, template template parameters,
  virtual base classes, `int (&r)[3]`, `std::function<int(int)>()`

Known and not refused: `auto r = b[5]` of a bitset is a copy here, and
in C++ it follows the bit.

Not run here: Tom's ooRexx 5.3.0 r13196. The runs were on 5.3.0 from the
GitHub mirror; the build host runs its own.

## v36.0 long double, views that are views, one rule for overloads, and raw memory (26 Dec 2026)

- Architecture: Tom Dyer.
- Interpreter up to v31.0: Muse. The lane is held for Muse.
- v32.0: Claude (Fable 5.2), on a candidate of Claude (Opus 5.6).
- v33.0 to v36.0, their tests and this section: Claude (Opus 5.6).

### Wrong and silent in v35.0, right or refused by name in v36.0

1. An overload that is a template was chosen without a look at its
   constraints or at const: of two member templates with `std::integral`
   and `std::floating_point` the first one always ran; `h(T&&)` never beat
   `h(const int&)`; `m<double>(1, 2)` ran a plain function;
   `f(vector<T>)` was not preferred to `f(T)`.
2. A std::string_view was a copy: a change in the string was not seen
   through it. It is a view now. One of a string that is gone is refused,
   and so is one of a string that has grown or shrunk since.
3. `vector v{a, b}`, `f({a, b})`, `v = w`, `v = {..}`, assign, and the
   assignment of a map, optional or variant made too few copies, or ended
   too few objects; use_count() was wrong after some of them; a
   vector<optional> shared its elements after an assignment.
4. The right side of an assignment was evaluated after the left:
   `m["a"] = m.size()`, `a[i++] = i`.
5. An array of char added to, or compared with, a string was the text
   "[a b ]".
6. A local `using T = ..` went on after its block, into later templates.
7. When a base or a member threw in a constructor that the compiler makes
   up, what was ready before it was not ended.
8. `pair<int&, string&>` held copies; Fix<8> to Fix<4> copied the members
   and did not call the conversion operator; `tuple_size_v<decay_t<T>>`
   was 1; a defaulted == of a class with a pointer to `this` was false.
9. `W c(2.5)` of a class template left T unknown inside W, and a question
   like is_arithmetic_v<T> was then answered with no. A type that is not
   known in such a question is refused now.
10. `string{it, it}`, `vector<string>{2, "a"}`, `string_view q{"ab"}`, a
    member `a(n, 'x')`, and ~, << and >> of a bitset.
11. A long double was a double.
12. Found by the Bench chat (REQ-00015489): a pack of arguments by
    reference was copied, and std::forward on a pack moved what had a
    name; what() of the program's own under std::runtime_error was passed
    over; delete for new[], delete[] for new, and free() for new went
    through without a word. The first two answer as g++ does, the third is
    refused.
13. Inside a namespace a global function hid the function of the same name
    in that namespace.

### New

- long double as x86 has it: 64 bits of mantissa in arithmetic, <cmath>,
  printing, reading, numeric_limits and LDBL_*.
- What an iterator points to is known in template arguments, with
  iterator_traits, iter_value_t and the iterator concepts.
- Raw memory: placement new, `p->~T()`, ::operator new and delete,
  std::allocator, construct_at, destroy, uninitialized_copy and its kin,
  alignas buffers. An object that is not there cannot be read.
- 60 algorithms that were missing (heaps, scans, search, find_end,
  shift_left, set_symmetric_difference, erase_if, ..). They are written in
  C++ inside the interpreter and read when they are first called. The
  heaps move elements as libstdc++ does.
- Value and default initialisation are apart: `map<int, P>` and
  `vector<P>(3)` of a plain struct start as zero (they were refused as
  not initialised), `P p;` does not.
- Virtual base classes; class templates inside classes; template template
  parameters; packs of values and of types, index_sequence; variable
  templates; `M T::*m` as a parameter; members with && and const&;
  mutable members; statics of the class around a nested class.
- `struct I;` inside a class and `struct W::I { .. }` outside, defaulted
  members outside, ::f(), `vector<int>(3, 1)` after using namespace std.
- std::any with its checks, throw_with_nested, sscanf, noexcept(..) as a
  question, structured bindings over a range of the program's own, for
  with an initialiser, `{.a = 1, .b = {.c = 2}}`, hexadecimal floats,
  `int (&r)[3]`, `char const*`, static arrays of a class.

### Measured

Judge: g++ 13.3 with the address and undefined sanitizers.

| test | v35.0 | v36.0 |
|---|---|---|
| C corpus, 240 programs: as the manifest says | 238 | 238; the other 2 differ on purpose |
| the Bench chat's 220 checks (dev4), run here | 220 | 220 |
| the Bench chat's 230 checks (dev5), run here | 230 | 230 |
| 382 small cases made for v36.0: right | 112 | 382 |
| the same: wrong and silent | 58 | 0 |
| the same: refused | 212 | 0 |
| gate mix, 1,200 new programs, seed from the clock | 1200 | 1200 |
| tests/patterns, 600 new programs (seed 77000) | 600 (seed 76000) | 600 |
| 21 programs with undefined behaviour: refused | 21 | 21 |

The 382 cases were made from faults that were found, so the column for
v35.0 is not a rate. The gate run is this package's own driver, not an
official gate run.

First run of each batch of whole programs, before anything was mended
for it:

| batch | programs | v35.0 right / wrong | v36.0 as it then was, right / wrong |
|---|---|---|---|
| blind36 | 14 | 3 / 2 | 3 / 2 |
| blind36b | 14 | 7 / 0 | 7 / 0 |
| blind36c | 14 | 4 / 0 | 7 / 0 |
| blind36d | 12 | 6 / 0 | 7 / 0 |

All others were refused. So a new program of 20 to 40 dense lines still
has less than an even chance to run at once (24 of 54); 2 of 54 were
wrong without a word, both in the first batch: a use_count() after a
list in braces, and an array of char added to a string. 52 of the 54
agree now. The author of the batches and of the interpreter is the same;
the Bench chat's private set is the better judge.

The Bench chat's round of 42 unseen programs was run on v35.0, not on
this version: 21 of 30 right, 2 wrong without a word, 7 refused. All that
it names by a program is mended here; its programs themselves were not
seen, so a new round on v36.0 is the test that counts.

Most of the 58 silent faults came from short lines that ask one question
each, not from the whole programs. That is where the next ones are.

run_tests.sh takes about 6 minutes here.

### Open (tests/open, and others)

All refused:

- std::packaged_task and std::condition_variable (thread_sum)
- pointers into two equal string literals as one range (number_format)
- nested_exception as a base (blind34d_excpt)
- a pack in the arguments of a variable template; a class template inside
  a class template; copies of an object with a virtual base
- node handles (map::extract), offsetof, sizeof with alignas
- new (place) in the place of a variable or a union member
- deduction guides that say more than a constructor
- the same member name in a base and a derived class

Known and not refused: `auto r = b[5]` of a bitset is a copy here, and
in C++ it follows the bit.

Not run here: Tom's ooRexx 5.3.0 r13196. The runs were on 5.3.0 from the
GitHub mirror; the build host runs its own.

## v37.0 C++ from the manual: the grammar chapter by chapter, flavours as modules, and an ILE C++ mode (26 Dec 2026)

- Architecture: Tom Dyer.
- Interpreter up to v31.0: Muse. The lane is held for Muse.
- v32.0: Claude (Fable 5.2), on a candidate of Claude (Opus 5.6).
- v33.0 to v36.0: Claude (Opus 5.6).
- v37.0, its tests and this section: Claude (Fable 5.2).
- Taken from the C interpreter of ChatGPT (v0.14): headers that the host gives
  (`engine~headers`, a directory name -> text). Its Bench API (JSON lines and
  MCP) is not copied here yet.

### Method

Up to v36.0 the tests were programs. v37.0 goes by the standard: for each
chapter there is a file of probe lines in `tests/manual`, each line a small
program that uses the forms of that chapter. Each line was run on g++ 13.3
(`-std=c++20`, address and undefined sanitizers) and on the interpreter, and
classed as right, refused by name, or wrong. Every wrong answer was mended.
A refusal was mended where the form is in common use; the others are in
`tests/manual/OPEN.txt`, and each of them is refused, not answered.

### The matrix

| Chapter of the standard | File | Lines | Right in v37.0 |
|---|---|---|---|
| Lexical conventions [lex] | lex2.txt | 14 | 13 |
| Preprocessing directives [cpp] | cpp.txt | 16 | 16 |
| Basics [basic] | basic.txt | 22 | 22 |
| Standard conversions, comparisons [conv] | conv.txt | 11 | 11 |
| Expressions [expr] | expr.txt | 19 | 19 |
| Statements [stmt] | stmt.txt | 9 | 9 |
| Declarations [dcl] | dcl.txt | 15 | 15 |
| Classes [class] | class.txt | 16 | 15 |
| Overloading [over] | over.txt | 6 | 6 |
| Templates [temp] | temp.txt | 14 | 14 |
| Exception handling [except] | except.txt | 8 | 8 |
| Library: type traits [meta] | lib_traits.txt | 5 | 5 |

155 lines, 153 right, 2 refused by name (complex literals `3.0i`; a data
member with the same name in two bases). 16 more forms were taken out of the
lines after they showed a refusal, so that the rest of each line is measured;
they are listed in `tests/manual/OPEN.txt`.

Not done in v37.0: the library header by header. Only `<type_traits>` has
probe lines. Modules are not supported: `import` and `export` lines are
passed over, as before. Coroutines are as in v36.0.

The lines are kept as 119 small cases (`tests/small/v37_*`). v36.0 on the
same 123 lines: 50 right, 68 refused, 5 wrong and silent.

### Wrong and silent in v36.0, right or refused by name in v37.0

1. A class with its own `operator new` and `operator delete`: they were
   not called.
2. `using B::f;` in a class was passed over: a call chose among the
   functions of the derived class only.
3. An array given to `h(double)` and `h(int*)` chose `h(double)`. A pointer
   was taken for a number, and a number for a pointer.
4. `decltype((x))`, `decltype` of a reference, of `*p`, of `++i`, of a call
   that gives a reference: the `&` was lost. `decltype(auto) k = (a);` was
   refused or a copy.
5. A lambda with `-> decltype(auto)` gave a copy where it gives a reference.
6. `new std::vector<int>{1, 2}` made a vector of 1 element.
7. `goto` out of a block did not end the objects of that block.
8. `std::uncaught_exceptions()` stayed 1 after a handler was done.
9. `*p` with `p` a `char*` or `unsigned char*` into an `int` gave the whole
   `int`. A read of an object through a pointer to another type of another
   size is now refused as UB.
10. `dynamic_cast<void*>(b) == &d` was 0.
11. An `operator&` of a class was not called.
12. A bit-field after `++` kept bits beyond its width; a `bool` bit-field
    set to 1 was -1.
13. `std::common_type_t`, `std::conditional_t`, `std::make_unsigned_t`,
    `std::remove_pointer_t`, `std::add_pointer_t` and others were left as
    text: `std::is_same_v` with them was 0. 22 type transformations are now
    worked out; `std::invoke_result_t`, `std::common_reference_t` and
    `std::unwrap_reference_t` are refused by name.
14. A deduction guide of the program was passed over: `R r(b, e)` was an
    `R` without its argument. `decltype` of `std::pair p(1, 'c')` was not
    `std::pair<int, char>`.
15. `auto d = "s";` was a `std::string` for `sizeof` and `decltype`.
    `f(auto x)` given `"s"`: `sizeof(x)` was 32.
16. `template<auto V>` given `'c'` or `5L` took it for an `int`: now refused.
17. `typeid(p)` with `p` a pointer gave the class of the object.
18. `e.insert({a, b, c})` on a set with a comparison object was refused in a
    way that looked like a crash; a set of a class given one braced key is
    still one key.

### New in the grammar

- Translation phases 1 to 4 are a class of their own, `CppPreprocessor`:
  line splices, macros with hide sets, `#`, `##`, `__VA_OPT__`, `#if` with a
  full expression, `__has_include`, `__has_cpp_attribute`, `#line`, and all
  476 predefined and 139 library feature-test macros of g++ 13.
- One rule for numbers: hex floats, binary, separators, every suffix, user
  literals in raw and template form. `L'x'`, `u'x'`, `U'x'`, `u8'x'`.
  `wchar_t`, `char8_t`, `char16_t`, `char32_t` (as the integer types they
  have on x86-64 Linux; they are not types of their own in overloads).
  Alternative tokens and digraphs.
- One rule for declarators: `int (*f(int))(char)`, `int (&r)(int)`,
  `int (**pp)(int)`, `int (*row)[3]`, `typedef int F(int)`,
  `using F = int(int)`, `typedef int A3[3]`, arrays of three and more
  dimensions, `int w(7);`.
- `volatile`, `extern`, `extern "C"`, `thread_local` (refused when a thread
  is started), `constinit`, inline namespaces by their full name, `alignas`
  on a class, `std::max_align_t`.
- Enumerations: without a name and with a base, `using enum`, `E v{7}`,
  enumerators as template arguments.
- Structured bindings outside of functions. `auto e = {1, 2, 3};` and the
  members of `std::initializer_list`.
- Default arguments that a declaration gives before the definition.
  Braces left out in aggregates. Members of a union without a name by
  designator. Static member arrays defined outside the class.
- Lambdas: `[&r = x]`, `[*this]`, `[]<class T>(T a)`, `constexpr`,
  `noexcept(..)`, `mutable` in any order, `-> decltype(auto)`.
- `throw` as an expression (`c ? throw 1 : 2`). Declarations as conditions
  of `for`; `switch (init; x)`; `switch` without braces.
- Operators of a class: `,`, `&&`, `||`, unary `&`, `->*`, `new`,
  `delete`, `new[]`, `delete[]`.
- `f(...)`; `-> decltype(expr)` is also a constraint (SFINAE by return
  type); `std::integral auto x` as a parameter; deduction guides; library
  templates as template template arguments; `t.template f<int>()`.
- Comparison categories: `std::strong_ordering::less`, `std::is_lt` and
  kin, `std::partial_ordering::unordered` for NaN.
- `<type_traits>`: more than 45 questions about classes (`is_copy_constructible`,
  `is_trivially_copyable`, `is_standard_layout`, `is_aggregate`,
  `is_abstract`, `is_final`, `is_constructible` ..), `rank`, `extent`,
  `alignment_of`, and the 22 type transformations.
- The ends of a program: `std::exit`, `std::atexit`, `std::_Exit`,
  `std::quick_exit`, `std::abort`, `std::terminate`, `std::set_terminate`.
  Where output is not flushed at `abort` or `_Exit`, the run is refused:
  what is lost is not given by the standard. Pointers as exceptions,
  caught by a pointer to a base class. `typeid(x).name()` as g++ spells it,
  for the simple types and classes; `hash_code`, `before`.

### Flavours of C++ as modules

A flavour is an object of a class made from `CppDialect`. It says what its
compiler defines before the first line (`predefined`) and which built-in
functions it adds (`builtin`). Feature sets are mixin classes that a flavour
inherits; the first one is `CppSyncBuiltins`, the GCC atomic memory access
built-in functions (`__sync_fetch_and_add`, `__sync_bool_compare_and_swap`,
`__sync_lock_test_and_set` and their kin; a pointer moves by bytes).

    engine = .CppEngine~new
    engine~dialect = .CppDialectIle~new(options)     -- options: .nil or a directory
    engine~run(source, input)

- `CppDialectGcc` (in `CppInterpreter.cls`): g++ 13 on x86-64 Linux. It is
  the flavour where nothing is given. Nothing changes for the Bench.
- `CppDialectIle` (in `src/CppDialectIle.cls`, a module of its own): the
  ILE C++ compiler of IBM i. Its predefined macros are those of the IBM i
  reference "ILE C/C++ Predefined Macros", by the compiler options LANGLVL,
  DFTCHAR, RTTI, OPTIMIZE, TGTVRM, SYSIFCOPT, TERASPACE, STGMDL, DTAMDL,
  RTBND and LOCALETYPE. The macros of g++ are not defined in this mode.
  `rexx cpp.rex --ile file.cpp` runs a file in this mode.

What the ILE mode does not do yet: the sizes of types (16-byte pointers,
64-bit `long double`), `char` without a sign, EBCDIC, packed decimal
(`_DecimalT`), record I/O, `#pragma` of ILE, calls to CL and RPG. These are
the next feature sets; the ILE C/C++ Programmer's Guide (SC09-2712) is the
manual for them. No ILE compiler was at hand: the mode is made from the IBM
documents, and its default options (LANGLVL(*EXTENDED), DFTCHAR(*UNSIGNED),
no RTTI, TGTVRM 750, `__IBMCPP__` 1310, `__cplusplus` 199711L) are what
those documents say or imply, not what a compiler was seen to do.

### Measurements

- Asserts 60 of 60; gate cases 24 of 24; small cases 1,167 of 1,167;
  recorded 47 of 47; whole programs 40, 114, 88, 59, 54 of the same; 21 UB
  programs refused; dialects 4 of 4.
- C corpus of the C interpreter (v0.14 has the same 240 programs): 238 as
  the manifest says, 2 different on purpose, as before.

### Open

`tests/manual/OPEN.txt`, and from v36.0: `std::packaged_task`,
`std::condition_variable`, `std::nested_exception` as a base, a class
template inside a class template, copies with a virtual base, node handles,
`offsetof`, the `std::bitset` reference proxy. New: the library chapter by
chapter; `std::reference_wrapper` in expressions; `<system_error>`;
`std::complex` literals; wide strings; modules; a function-try-block on a
constructor; `std::is_constant_evaluated`.

## v37.1 a third flavour: IBM Open XL C/C++ for AIX (26 Dec 2026)

- Architecture: Tom Dyer. Code, tests and this section: Claude (Fable 5.2).
- The interpreter itself is as in v37.0, with one change: a flavour can
  give a macro with parameters (an index such as `name(v,r,m)` in the
  directory that `predefined` returns).

`src/CppDialectOpenXlAix.cls` is the flavour `aix-openxl`: IBM Open XL
C/C++ for AIX 17.1.2, which stands on Clang 17. Its predefined macros are
those of the User's Guide, chapter 8, tables 15 to 20: `__open_xl__`,
`__open_xl_version__`, `__open_xl_vrm__`, `__open_xl_ver__(v,r,m)`,
`__clang__`, `__VERSION__`, `_AIX`, `__HOS_AIX__`, `__TOS_AIX__`,
`_BIG_ENDIAN`, `__powerpc__`, `__64BIT__`, `_ARCH_PPC` to `_ARCH_PWR10` by
`-mcpu`, `__EXCEPTIONS`, `__GXX_RTTI`, `__LONGDOUBLE64`, `__OPTIMIZE__`,
`__ALTIVEC__`, `__VEC__`. Options: BITS,
MCPU, STD, CHAR, EXCEPTIONS, RTTI, OPTIMIZE, ALTIVEC, LONGDOUBLE64, VERSION,
RELEASE, MODIFICATION, FIXLEVEL, CLANG.

It has two feature sets: `sync`, and the new `power` (class
`CppPowerBuiltins`): the XL names of chapter 9 that count and multiply,
`__cntlz4`, `__cntlz8`, `__popcnt4`, `__popcnt8`, `__poppar4`, `__poppar8`,
`__abs`, `__labs`, `__llabs`, `__mulhw`, `__mulhwu`, `__mulhd`, `__mulhdu`.
The other built-in functions of chapter 9 (vectors, BCD, FPSCR, traps,
cache, transactional memory) are not there: a call is refused as an
undefined function.

    rexx cpp.rex --aix file.cpp
    engine~dialect = .CppDialectOpenXlAix~new(.directory~new~~put("pwr9", "MCPU"))

### Fail closed (as the C interpreter of ChatGPT, v0.17, does it)

ChatGPT made the same thing for C at the same time: `CDialect`,
`CDialectIle`, `CDialectAix`. Its rule is better than the one v37.0 had,
and v37.1 takes it: a flavour does not say one thing and do another.

- Every flavour answers `name`, `abi`, `byteOrder`, `longDoubleBits`,
  `featureSets`, `predefined`, `builtin`. The names are the same as in the
  C interpreter: `ile`, `aix-openxl`.
- `aix-openxl` is the subset `-m64 -fsigned-char`. 32-bit mode and plain
  `char` without a sign are refused when the flavour is made
  (`ABI_UNSUPPORTED`).
- `ile` is the subset DFTCHAR(*SIGNED) TERASPACE(*YES *TSIFC)
  STGMDL(*TERASPACE) DTAMDL(*LLP64), with pointers of 8 bytes. That is what
  it has where no option is given, although the compiler itself has
  DFTCHAR(*UNSIGNED) and DTAMDL(*P128); those are refused. This changes
  v37.0, where the ILE mode said `__CHAR_UNSIGNED__` and kept `char` signed.
- On both, a look at the bytes of an object (a `char*` into an `int`, a
  union read through another member, `memcmp`, `std::bit_cast`) is refused:
  they are big-endian and the engine keeps bytes least byte first. `long
  double` is refused: 64 bits there, 80 in the engine. EBCDIC is not
  modelled.

No AIX compiler was at hand: the flavour is made from the IBM documents. The
default `__cplusplus` (201703L) is an assumption; the manual gives no value.
`__open_xl_ver__` is written without the cast to `unsigned int` that the
manual shows, because a cast cannot stand in `#if`.

Tests: `tests/dialect_check.rex`, 15 of 15.

## v37.2 byte order and plain char by flavour (26 Dec 2026)

Architecture: Tom Dyer. Coding of v37.2: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

The C interpreter of ChatGPT (v0.17 to v0.19) gives each dialect its byte order, its plain char and, on AIX, its
32-bit or 64-bit mode. v37.1 of this interpreter refused a look at the bytes on a big-endian flavour and refused
plain char without a sign. v37.2 models both. It does not model 32-bit AIX: that is still refused.

What a flavour now decides:

- `byteOrder`: "little" or "big". One place makes the bytes of a number (`bytesOf`) and one place reads them back
  (`fromBytes`); both ask the flavour. memcpy, memset, memmove, memcmp, std::bit_cast, unions that are read as
  another member, and a `char*` / `unsigned char*` to an object (read and write) all go through these two.
  `std::endian::little`, `big` and `native` are new; `native` is what the flavour says.
- `plainCharSigned`: 1 or 0. With 0, `char` holds 0 to 255: conversions, `++`/`--`, characters read from strings and
  literals, bytes made into a char, CHAR_MIN / CHAR_MAX, numeric_limits<char>, is_signed / is_unsigned.
  ILE: DFTCHAR, *UNSIGNED where nothing is given (as the compiler). AIX: CHAR, SIGNED where nothing is given (as the C
  interpreter; the documents at hand do not give the default of the compiler - give CHAR where it matters).
- `optionNames`: the options the flavour knows. An option with another name is refused when the flavour is made
  (`ABI_UNSUPPORTED: the option NAME - flavour F`), so a spelling mistake does not give the default in silence.

Mended in the engine itself, on every flavour:

- A pointer to the bytes of a class object had its own table of member sizes (8 for everything but char, bool, int,
  unsigned, float, short). `std::uint16_t` members gave wrong bytes: v37.1 answered 2100 where g++ answers 2143 for
  `struct S { uint16_t a, b; } s{0x0102, 0x0304}`. Reading and writing now use the layout that sizeof and memcpy use.
- A byte of a float or a double through a pointer was worked out from the number, not from its IEEE bits. Now from the bits.
- An index past the size of a plain value read 0; it is now refused (`byte index out of bounds`).
- `signed char` was read as plain `char`. It is now its own type: overloads on char / signed char / unsigned char
  pick the right one, and `std::is_same_v<signed char, char>` is false.

Checks: `tests/dialect_check.rex` has 22 checks (was 15): the same program on gcc, aix and ile for byte order, five
for plain char, three for refused options. `tests/bigendian/` keeps two programs with the answers that the AIX flavour
gives; the answers were worked out by hand from the big-endian encoding, line by line. No IBM compiler and no
big-endian machine were at hand: the little-endian side is compared with g++, the big-endian side is not compared
with any compiler.

Still refused or not modelled: AIX 32-bit mode (BITS 32); DTAMDL(*P128); long double on ILE and AIX; EBCDIC;
a memset or memcpy that ends inside a number; a template whose T is an array type under sizeof.

## v37.3 AIX: plain char has no sign where nothing is given (26 Dec 2026)

Architecture: Tom Dyer. Coding of v37.3: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

The flavour aix-openxl had plain char with a sign where CHAR was not given. The compiler has it without a sign
(-funsigned-char is the default; IBM, XL C/C++ for AIX, language reference, Character types, and compiler reference,
-qchars). v37.3 follows the compiler: CHAR is UNSIGNED where nothing is given, CHAR SIGNED is -fsigned-char.
A program that ran on aix-openxl with no CHAR option can give another answer than on v37.2; that is the mend.

Macros: only `__CHAR_UNSIGNED__` is defined, and only without a sign. `_CHAR_UNSIGNED`, `_CHAR_SIGNED` and
`__CHAR_SIGNED__` are macros of XL 16.1; the migration guide of Open XL 17.1.2 (GC28-3309-02) lists them as gone.

Checks: dialects 26 (was 24). Nothing else in the engine changed.

## v38.0 long long is a type of its own (26 Dec 2026)

Architecture: Tom Dyer. Coding of v38.0: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

Why: the next step for the AIX flavour is its 32-bit mode, where long has 32 bits and long long has 64. Up to v37.3
the parser read `long long` as `long` and `unsigned long long` as `unsigned long`. So the two could not have
different sizes, and on every flavour, g++ included, some programs got a wrong answer without a word.

Wrong answers that are mended (v37.3 against g++ 13.3):

- Overloads `f(long)` and `f(long long)`: `f(1LL)` called `f(long)`. The same for the unsigned pair.
- `std::is_same_v<long, long long>` was true. `std::is_same_v<std::size_t, unsigned long>` was false.
- A specialisation `T<long long>` and one for `T<long>` were one.
- `typeid(long long).name()` said `l`; it is `x`, and `y` for unsigned long long.
- A local `short`, `unsigned long`, `unsigned char`, `signed char` or `unsigned short` that was never set, and a class
  member or array element of those types, was read as 0. It is now refused as UB, as int, long and double were.

What changed in the engine:

- The parser keeps `long long` and `unsigned long long`. Literals with LL and ULL have those types.
- Arithmetic: the sum is done as before in 64 bits; the type of the result follows the standard
  (long long with unsigned long gives unsigned long long). `commonType`, conversions, sizeof, make_signed,
  make_unsigned, numeric_limits, printf and typeid know the two types.
- `arithType` is the one test for "a number that has no value until it gets one".
- A class template with `long long` in its arguments has a blank in its name; one place cut the name at the blank.

Not in v38.0: the 32-bit mode itself. BITS 32 on aix-openxl is still refused. What is left for it: the size of
long, of pointers and of size_t taken from the flavour in sizeOf, convert, the limits, the literals and the
arithmetic (51 places name a 64-bit limit).

One point where C and C++ differ on purpose: the C interpreter defines `_CHAR_UNSIGNED_` (one underscore each side)
on AIX, after a note in the migration guide. This interpreter does not. The table of predefined macros in the User's
Guide, chapter 8, has `__CHAR_UNSIGNED__` only, and the note reads like that name with a typing mistake. A macro that
the compiler does not define would send `#ifdef _CHAR_UNSIGNED_` code the wrong way.

Checks: tests/manual/longlong.txt, 15 probe lines, each as g++ answers, also as small cases v38_longlong_*.
tests/unset_check.rex: 36 checks.

## v38.1 library entry points outside the interpreted program (26 Dec 2026)

Architecture: Tom Dyer. Coding of v38.1: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

Tom's design, the same for the C interpreter of ChatGPT: three layers.

| Layer | How it runs |
|---|---|
| The C++ of the program | interpreted in ooRexx, all of it; nothing is compiled |
| A library | modelled in the engine, or an entry point into the host that is approved and plugged in |
| The operating system | not in this package |

A program that uses OpenSSL does not get OpenSSL interpreted. It gets an entry point.

- `CppLibrary` (in CppInterpreter.cls) is the base class: `name`, `headers` (header name -> text of macros),
  `functionNames`, `call(engine, name, args)`. `engine~addLibrary(library)` plugs one in. Without it the header is
  refused as before (`no such header here`). A function of the program's own with the same name wins.
- The boundary is checked and written down. `engine~bytesIn(pointer, count, name)` reads the bytes of the program's
  objects with the checks of memcpy: bounds, lifetime, every byte set. `engine~bytesOut(pointer, bytes, name)` writes
  through the checked writes, so the writer of each byte is known. `engine~foreignJournal` gets one entry for each
  call: library, function, SHA-256 of the input, count of bytes in, output in hex, provider.
- `src/CppLibOpenSsl.cls` is the example: `SHA256`, `SHA512`, `MD5` in the one-shot form
  `F(const unsigned char* d, size_t n, unsigned char* md)`, with `<openssl/sha.h>`, `<openssl/md5.h>`, `<openssl/evp.h>`
  for the DIGEST_LENGTH macros. The digest is done by oorexx_crypto. SHA-256 goes through the Foreign Runtime switch
  where it is installed; SHA-512 and MD5 have no Foreign Runtime provider in oorexx_crypto v0.8.7 and are pure ooRexx.
  The journal says which. Refused by name (`API_UNSUPPORTED`): md == NULL, SHA1, SHA224, SHA384, the Init/Update/Final forms.

    rexx cpp.rex --openssl examples/openssl/digests.cpp

Check: tests/library_check.rex, 10 checks. examples/openssl/digests.exp is the answer of the real OpenSSL (libcrypto 3,
compiled with g++ 13.3) on the same program; the interpreter gives the same bytes.

Not there: a general adapter that calls any native library through Foreign Runtime v0.22.6 by its ABI. This version
goes through estate classes only. The journal is written; replay from the journal is not there yet.

Also mended in v38.1: `new T[n]` was refused with a parse error for every type of more than one word and for
short, long and unsigned (`new unsigned char[n]`, `new long[n]`). All integer types are taken now.
Still refused: `sizeof(unsigned char[3])`, the size of an array type of more than one word.

## v38.2 the shared library connector (26 Dec 2026)

Architecture: Tom Dyer. Coding of v38.2: Claude (Fable 5.2). Written by: Claude (Fable 5.2).
The connector core (package oorexx_rexxmas_connector, RexxmasConnector.cls) is by Luna / ChatGPT.

Tom's decision of 26 Dec: library connectors that are selected one by one and are shared by the C, C++ and
Objective-C interpreters. Apart from one another: the dialect of the language, the ABI of the guest, the contract of
the library, the ABI of the provider, and which provider (native through the Foreign Runtime, modelled, dummy, recorded).

What v38.2 does:

- `src/CppConnectorLibrary.cls` is the adapter. It is a CppLibrary of v38.1 that takes any LibraryConnector:
  `e~addLibrary(.CppConnectorLibrary~new(connector))`. It works from the contract alone; it has no code for any one library.
  A number goes across as a number, so the width and byte order of the guest do not go across. Bytes go unchanged.
  A number that comes back into a guest object is written in the byte order of the flavour.
- The destination of every output is looked at before the provider is called. After the call the outputs are written
  through the checked writes, and the ids of those writes go to the connector (`finishWrites`).
- `src/CppLibOpenSsl.cls` has no digest code any more. The contract and the modelled provider are in the package
  oorexx_rexxmas_connector_openssl: one implementation for all three interpreters.
- `connector~journal` has the full events (schema rexxmas.connector.event/1). `engine~foreignJournal` keeps the short form.
- Replay: `.RecordedProvider~new(events)` in place of the provider gives the same answers with no crypto run.
  Another guest ABI or another input is refused.

The interpreter itself does not need the connector packages: `CppInterpreter.cls` has no `::requires` for them, and
`cpp.rex` loads them only for `--openssl`.

Check: tests/connector_check.rex, 24 checks: the digests of the real OpenSSL on gcc, aix-openxl and ile; the events;
replay; replay on another ABI and with another input refused; seven bad calls refused; a fixture with 32-bit and
64-bit numbers on a little-endian and on two big-endian flavours.

Not there: CSTRING_IN and HANDLE in the adapter; stateful functions (the core v0.1 has none); a NATIVE provider;
secrets. tests/library_check.rex of v38.1 is gone: connector_check.rex has its checks.

## v38.3 AIX 32-bit mode: long of 32 bits (26 Dec 2026)

Architecture: Tom Dyer. Coding of v38.3: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

`aix-openxl` with BITS 32 is `-m32`: the ABI name is `aix-power32-integer`. Up to v38.2 it was refused.

    e~dialect = .CppDialectOpenXlAix~new(.directory~new~~put(32, "BITS"))

What a flavour now says, and the engine asks: `longBits` (64 or 32) and `pointerBytes` (8 or 4).
With 32 (source: IBM Open XL C/C++ for AIX 17.1.2 migration guide GC28-3309-02, chapter 4, tables 13 to 16;
User's Guide SC28-3312-02, table 15, `__SIZE_TYPE__`):

- long, unsigned long, size_t, ptrdiff_t and pointers have 4 bytes. long long and int64_t have 8.
  int64_t, uint64_t are long long and unsigned long long. size_t is the same type as unsigned.
- Arithmetic follows the usual conversions with that width: long with unsigned gives unsigned long;
  long long with unsigned long gives long long; unsigned long wraps at 2^32; long past its ends is refused as UB.
- A number in the source that does not fit a 32-bit long is long long; a hex number with L that fits 32 bits is
  unsigned long. LONG_MAX, LONG_MIN, ULONG_MAX, SIZE_MAX, PTRDIFF_MAX and numeric_limits follow.
- printf: %ld, %lu, %zu and %td take 32 bits; %lld and %jd take 64. %ld of a long long is refused as UB.
- std::stol and std::stoul throw out_of_range past 32 bits.

Nothing changes for the flavours with a 64-bit long: every edit asks `self~narrow` first.

Checked against the IBM tables: the six constants of table 15 give 2147483647, -2147483648, 0, -1, 0, -1; the
three shifts of table 16 give fffffffe, 0, fffffffe. One sentence of the guide is not followed: it says that
4294967295 without a suffix is an unsigned long of 4 bytes in 32-bit mode. That is the rule of C90. In C++ (and the
compiler is Clang) a decimal number without a suffix is never unsigned: it is long long, 8 bytes.

Checks, tests/width_check.rex, 19: three files of 300 witnesses for LP64 on gcc and on aix-openxl 64, three files of
300 for ILP32 on aix-openxl 32; the tables; a program worked out by hand; six refusals. The witnesses are made by
tests/width/witness_gen.rex, an ooRexx program with its own model of the conversions that shares no code with the
interpreter. The model agrees with g++ 13.3 with the undefined-behaviour sanitizer on the 900 LP64 witnesses. For
ILP32 there was no compiler at hand (no 32-bit g++ libraries, no IBM compiler): the model is the only judge there.
All 1191 kept small cases were also run once with BITS 32, before the last two mends: 1127 gave the kept answer,
27 another answer (sizes, byte order), 37 were refused (long double, chrono, real overflows of a 32-bit long).
All 27 were looked at by hand and are right for a big-endian ILP32 machine, with one reservation: the sizeof of a
library class (std::string, a container) is that of libstdc++ on x86-64 on every flavour; it is not that of AIX.

Fail closed with BITS 32: std::chrono is refused (its counts are 64 bits whatever long is).
Not modelled on aix-openxl, in both modes: the "power" alignment of AIX, where a double that is not the first member
of a struct is aligned to 4 bytes. The engine lays structs out by natural alignment. ptrdiff_t and intptr_t as long
is this interpreter's choice; the documents do not say. A std::hash value can be greater than 32 bits.

Mended on every flavour: `std::int16_t()`, `std::uint64_t()`, `std::size_t()` gave an int of 4 bytes; they give
a zero of their own type.

## v38.4 the power alignment rule of AIX (26 Dec 2026)

Architecture: Tom Dyer. Coding of v38.4: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

v37.1 to v38.3 laid out every class by natural alignment on aix-openxl. The compiler does not: its default is the
power rule (User's Guide SC28-3312-02, chapter 7, #pragma align: "power: Uses the RISC System/6000 alignment rules.
This is the default"; natural "also applies alignment rules to double and long double members that are not the first
member"). So `struct A { int i; double d; }` had 16 bytes here and has 12 on AIX. sizeof, the bytes of such a struct
and memcpy of it were wrong without a word on that flavour since v37.1. v38.4 mends that.

- The flavour answers `doubleFieldAlign`: 8 (natural) or 4 (power). aix-openxl has the option ALIGN: POWER where
  nothing is given, or NATURAL. gcc and ile are natural.
- With POWER a double that is a member is aligned to 4 bytes, also in an array of doubles and in a union. The class
  itself is aligned to 8 only where its first member is a double. long long keeps 8. alignof(double) stays 8.
- One rule, two places: `sizeOfClass` and the walk over the members that memcpy and the pointer to the bytes use.
- `#pragma align` in the source is refused on aix-openxl (the rule is fixed for the run; give ALIGN). `#pragma pack`
  was refused before and still is.

The size 4 is not in the documents that were at hand; they only say that the power rule differs for double members
that are not the first. 4 bytes is the rule of the AIX ABI as GCC for AIX has it, and `struct { int; double; }` of
12 bytes is the well-known case. No IBM compiler was at hand to confirm the numbers.

Also mended, for BITS 32: the pointer to the table of virtual functions and a reference member took 8 bytes in a
class; they take 4. (v38.3 had sizeof of such a class too great by 4 in 32-bit mode.)

Checks: tests/width_check.rex has 26 (was 19): the sizes program with natural alignment against g++ itself on gcc
and on aix-openxl ALIGN NATURAL; the same program and a bytes program with the power rule, kept answers worked out
by hand; 32 bits; #pragma align refused; a wrong ALIGN refused.

## v38.5 the standard library, header by header (26 Dec 2026)

Architecture: Tom Dyer. Coding of v38.5: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

The method of v37.0, now for the library: probe lines for each header, each line run on g++ 13.3 and here.
tests/manual/library has nine files, 49 lines: algorithm 10, numeric 4, string 8, containers 8, utility 6, cmath 4,
iostream 5, exception 2, iterator 2. All 49 give the answer of g++. They are also small cases v385_*.
tests/manual/library/OPEN_library.txt lists what was taken out of the lines because it is refused by name.

Wrong answers without a word that this found, all on every flavour, all mended:

- `it < end` on iterators. `for (auto p = v.begin(); p < v.end(); ++p)` ran zero times, and `it < e` printed
  gave an internal error. The four ordering comparisons now work for vector, deque, array, string and reverse
  iterators; two iterators of different sequences are refused.
- `std::plus<unsigned char>()(200, 100)` gave 300, `std::minus<unsigned>()(1, 2)` gave -1, `std::less<unsigned>()(-1, 1)`
  gave true, and `std::multiplies<long long>()(100000, 100000)` was refused as an overflow. A functor with a type
  now works in that type.
- `==` of two variants was false where both held the same value. `<` of two variants gave an internal error.
- `std::cout.fill(46)` and `std::setfill(42)` took the first digit of the number as the fill character.
- `decltype(std::declval<int&>())` was int; it is int&, and int&& for `std::declval<int>()`.
- `rexx cpp.rex file.cpp` gave an internal error for every program that writes to std::cerr (a variable named
  result in the script; ooRexx sets RESULT after every call).

New: std::not_fn; std::negate, logical_not, bit_and, bit_or, bit_xor, bit_not; std::make_optional, std::make_any;
std::front_inserter, std::inserter (also into a set or a map); forward_list insert_after, emplace_after,
erase_after, reverse, sort, unique, remove, merge; `s.insert(it, n, ch)`; std::remainder, std::nan;
std::cmp_less and its five kin, std::in_range.

The connector adapter writes intBits, longBits and pointerBits into the guest ABI of each event, the names that the
Objective-C adapter uses.


## v38.6 `<span>`, `<ranges>`, and elements that stay in their places (27 Dec 2026)

Architecture: Tom Dyer. Coding of v38.6: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

The next two headers of the library, by the method of v38.5. tests/manual/library has four new files, 29 lines:
span 4, ranges 14, views 6, reorder 5. All 29 give the answer of g++ 13.3 with sanitizers. They are also small
cases v386_*.

Wrong answers without a word that this found, all on every flavour and in every version before, all mended:

- A reference, a pointer or an iterator to an element, after an algorithm put the elements into a new order.
  `int& r = v[0]; std::sort(v.begin(), v.end()); std::cout << r;` printed the old value of v[0]: the reference went
  with the value. In C++ the element stays and its value changes. This held for std::sort, stable_sort, reverse,
  rotate, nth_element, partial_sort and std::ranges::sort, on vector, deque, array, a raw array and a string.
  Now every element is back in its place after the algorithm, with the value that came to that place.
- The order of equal elements after std::sort of more than 16 elements, and the order of the rest after
  std::nth_element and std::partial_sort. The standard leaves these open, so each answer was a possible one, but
  it was not the answer of g++. std::sort is now the introsort of libstdc++ (median of three, parts of 16, one
  insertion sort at the end, heap sort when it goes too deep), std::nth_element its introselect, std::partial_sort
  its heap select. A program that prints such an order now prints what g++ prints. std::stable_sort and list::sort
  are as before.
- Views. A view was a copy of the elements, made where the view was written, with the type vector<int>:
  - `for (int& x : v | std::views::filter(even)) x = 0;` changed nothing in v.
  - `auto big = v | std::views::filter(f);` did not see what the program did to v after that line.
  - std::views::take_while and std::views::drop_while gave all elements.
  - The function of a filter or a transform was called for every element at once. A function that counts or
    prints showed that.
- `std::rotate` gave nothing back. It gives the iterator to the element that was first.
- An assert of test_cpp.rex (ranges-coroutine) asked for `evens.size()` of a filter view and 3 as the answer.
  g++ does not compile that line: a filter view has no size. The interpreter now says so, and the assert asks for
  `std::ranges::distance(evens)`.

New: std::span. From a raw array, a vector, a std::array, a pointer and a count, two iterators; with and without
its element type; `std::span<const int>` as a parameter. subspan, first, last, size, size_bytes, empty, data,
front, back, [], begin, end, rbegin. A span holds no elements: it looks at the elements of the container, a write
through it is a write into the container, and an algorithm on a part of a span works on that part of the
container.

New: views as lazy objects (class CppRange). A view holds what it looks at and what it does; it holds no element.
- Adaptors: all, filter, transform, take, drop, take_while, drop_while, reverse, keys, values, elements<N>, join,
  split and lazy_split (a text by a character or a text; each part is a std::string_view), common. Factories:
  iota with and without an end, single, empty<T>, counted. Pipe form and call form. An adaptor can be kept in a
  variable, and `a | b` of two adaptors is an adaptor.
- A view of a container holds the container itself. A view of a temporary keeps that temporary.
- A range-for over a view asks for one element at a time (class CppCursor). The functions of the view are called
  at the same moments and as often as with libstdc++: a filter looks for its first element when the loop begins
  and keeps that place for the next loop; take goes one step on after its last element; a transform calls its
  function at each read; take_while calls its test at each comparison with the end.
- Where the view only chooses (filter, take, drop, reverse, keys, values, elements, join) the loop gets the
  element of the container itself, so `int& x` writes into the container.
- Members: begin, end, cbegin, cend, size (where the view has one), empty, front, back, [].
- begin(), end() and an algorithm on a view read the elements in one pass at that moment. That is the same as
  g++ as long as no function of the view changes or prints something. Where one does, as far as its text shows
  (an assignment, ++, --, <<, a call of a function that is not in a short list of library functions), this use is
  refused by name. A range-for over the same view is exact and is not refused.

New in std::ranges: size, ssize, empty, distance, begin, end, cbegin, cend, rbegin, rend, data, next, prev;
subrange of two iterators or of a range (size, empty, front, back, [], begin, end, `auto [first, last]`); minmax,
minmax_element, equal, unique, remove, remove_if, rotate, search, equal_range (the last six give a subrange);
the concepts range, input_range, forward_range, bidirectional_range, random_access_range, contiguous_range,
sized_range, common_range, view, viewable_range and borrowed_range for the containers of the library.

Also new: std::inplace_merge; `std::string_view(first, last)` of two iterators of one string or view (a view of
that same text); sort, reverse and rotate through a view of a part of a string.

Refused by name, listed in tests/manual/library/OPEN_library.txt: `std::ranges::subrange sr(a, b);` as a
declaration (with auto it works), next, prev and advance of a subrange, the result of std::ranges::copy as
`auto [in, out]`, a member function of a library class as the function of a view (`&std::string::size`),
std::ranges::range_value_t, `template <std::ranges::input_range R> f(R&&)` and `std::ranges::input_range auto&&`
as a parameter (by value and by const reference they work), std::sort by reverse iterators of a string, a
std::span of a string, split of what is no text, rbegin of a view, `<random>`.

Checks of v38.6: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1278, recorded 47, whole programs,
dialects 26, unset 36, widths 26); connector 24 of 24; C corpus 238 of 240, the other 2 on purpose. Bench dev4
220 of 220, Bench dev5 230 of 230, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.

## v38.7 the Bench round on v38.5 (27 Dec 2026)

Architecture: Tom Dyer. Coding of v38.7: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

The Bench chat (Claude, Opus 5.6) ran 38 whole programs that nobody had seen on v38.5 (REQ-00015815): of 26 good
programs 17 right, 7 refused, 2 wrong without a word; of 12 programs with a fault 10 named, 2 passed over. This
version mends the 2 wrong answers and names the 2 faults. The 7 refusals stay refusals; they are listed below.

Wrong without a word, on every flavour, both mended:

- A comparison taken for template brackets. `(a<-1)<<(0xF0>>4)` printed 11, g++ prints 115. The parser looks
  whether `a<` begins a list of template arguments. That look read the `>>` behind it as the end of the list and
  made a `>` of it; when the look failed, the token stayed a `>`, so `0xF0>>4` became `0xF0>4`. It was worse
  than the report says: `(a<b)<<(b>>4)<<(a<3)<<(b>>1)` printed 1401, g++ prints 14032. Now the token is a `>>`
  again when the look fails, and a list that ends in a `>>` of its own is no list of template arguments, so
  `a<b>>(c)` is a comparison with a shift.
- const lost at a reference of deduced type. `template<class T> int fw(T& t){ return k(t); }` given a const int
  called k(int&); g++ calls k(const int&). The same with T&&, `auto&`, `auto&&`, a const reference, an element
  of a const vector, a member of a const object, a function that gives a const reference, and through
  std::forward and std::move. Now the name of the parameter is const where the argument of the call is.

Faults that were passed over, now named:

- `string_view f(){ string s = "..."; return s; }`: a std::string_view of a local string that is gone when the
  function returns. A string by const reference, a static string and a literal are returned as before.
- `for (auto& p : m) if (p.first == 2) m.erase(2);` on a map: the loop goes on from an element that its body
  erased. Erasing another element, and erasing the element and leaving the loop with break, run as before.

tests/manual/library/bench2.txt has 3 lines with 60 forms of these, all as g++ answers; also small cases v387_*.

Still refused by name from that round: two structs of one name in two namespaces; std::throw_with_nested and
std::rethrow_if_nested; std::noskipws; a std::list given to a function template together with splice, remove_if
and sort(greater<>()); `(c.*p)()` with a pointer to a member function held in a map, std::mem_fn, std::invoke;
two parse errors "expected ; got {" (a template of two parameters with equal_range, nth_element and
set_difference; map::extract with a hash of the program's own).

Checks of v38.7: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1281, recorded 47, whole programs,
dialects 26, unset 36, widths 26); connector 24 of 24; C corpus 238 of 240, the other 2 on purpose. Bench dev4
220 of 220, Bench dev5 230 of 230, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.

## v38.8 `<random>` (27 Dec 2026)

Architecture: Tom Dyer. Coding of v38.8: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

The engines and distributions of `<random>`, with the numbers of libstdc++ 13 on x86-64: a program that prints
what it draws prints here what it prints after g++. tests/manual/library/random.txt has 8 lines; also small
cases v388_*.

- Engines: std::mt19937, std::mt19937_64, std::minstd_rand, std::minstd_rand0, std::default_random_engine. With
  and without a seed; seed(), discard(), min(), max(), also as `std::mt19937::max()`. An engine is a value: a
  copy goes its own way, a reference and a pointer do not. As a local, a global, a static, a member with and
  without an initialiser, in a vector, in a unique_ptr, caught by a lambda by value and by reference.
- std::uniform_int_distribution for every whole type: the method of libstdc++ 13 (the high half of a product
  for a 32-bit and a 64-bit engine, division for the others, two draws where the range is wider than the engine).
- std::uniform_real_distribution<double>, std::bernoulli_distribution, std::normal_distribution<double>, on
  std::generate_canonical as libstdc++ has it. 52 lines of 17 digits were compared with g++.
- std::shuffle as libstdc++ has it (two places from one draw where the engine is wide enough), on a vector, a
  string and a raw array; elements stay in their places, as in v38.6.
- rand(), srand() and RAND_MAX as glibc has them.
- std::random_device is refused by name: it gives other numbers at each run, so there is no answer to compare.

A fault of my own, made and mended inside this version, never published: I put the ten names of `<random>` into
one long list of type names, and names at the end of that list were no longer known, so `deque<int> q{1};`
after `using namespace std;` gave a parse error. The kept tests did not see it: they write `std::` nearly
everywhere. The names have a list of their own now, and line 8 of random.txt holds bare names of both lists.

Not in v38.8, found by the Bench round and still refused by name: `list<int>` without `std::` after
`using namespace std;` (a program may also name a variable list); std::noskipws; std::throw_with_nested; two
structs of one name in two namespaces; a pointer to a member function held in a map, std::mem_fn, std::invoke.

Checks of v38.8: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1289, recorded 47, whole programs,
dialects 26, unset 36, widths 26); connector 24 of 24; C corpus 238 of 240, the other 2 on purpose. Bench dev4
220 of 220, Bench dev5 230 of 230, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.

## v38.9 what the Bench round found refused (27 Dec 2026)

Architecture: Tom Dyer. Coding of v38.9: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

The Bench round on v38.5 (REQ-00015815) had 7 good programs that were refused. Four groups of them run now.
tests/manual/library/bench3.txt has 6 lines, all as g++ answers; also small cases v389_*.

- `list<int> l;` without `std::` after `using namespace std;`, also forward_list, unordered_set,
  unordered_multimap and unordered_multiset. A program may name a variable list, so the name is a type only
  where template arguments stand behind it and a name, a `*`, a `&` or a `::` behind those. `vector<int> list;`
  and `list.size() < n` still mean the variable; line 3 of bench3.txt holds that.
- std::noskipws: the next character as it is. A read of a number or a string that meets a blank after
  noskipws is refused by name.
- std::throw_with_nested and std::rethrow_if_nested, with exceptions of the library and of the program, any
  depth. The inner exception lives on inside the outer one.
- `int (S::*)()` as a type without a name: as a template argument (`map<string, int (S::*)()>`,
  `vector<int (S::*)(int) const>`) and on the right of using. And `s.*m["one"]`: what stands behind `.*` and
  `->*` may carry its own index or member access; before, only a plain name was read there. std::mem_fn and
  std::invoke with pointers to members ran already; the programs of the round fell at the type.

Still refused by name: two structs of one name in two namespaces; map::extract; `hash<int>()(x)` without
`std::`. The two parse errors "expected ; got {" of the round I could not make again from their description
(a template of two parameters with equal_range, nth_element and set_difference runs; an unordered_map with
a hash of the program's own runs with `std::hash`); I asked the Bench chat for the two programs.

Checks of v38.9: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1295, recorded 47, whole programs,
dialects 26, unset 36, widths 26); connector 24 of 24; C corpus 238 of 240, the other 2 on purpose. Bench dev4
220 of 220, Bench dev5 230 of 230, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.

## v39.0 two classes of one name in two namespaces (27 Dec 2026)

Architecture: Tom Dyer. Coding of v39.0: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

- `namespace a { struct P {...}; } namespace b { struct P {...}; }` was refused: "two classes with the name P".
  The interpreter keeps classes by their plain name. Now, before the program is parsed, each such class gets a
  name of its own (a__P, b__P): inside its namespace wherever P stands, outside wherever a::P stands, and after
  `using a::P;` wherever P stands. Members, constructors, statics, exceptions and containers of them work;
  lines 7 and 8 of tests/manual/library/bench3.txt. Limits, refused as before: a namespace inside another
  one, and a class of this kind reached through `using namespace a;`. A message of the interpreter about such
  a class shows the new name.
- tests/programs_v38 holds the two faults that v38.7 names, as kept programs that must be refused by name: a
  std::string_view of a local string that a function returns, and a range-for over a map that goes on from an
  element its body erased. They had no kept test before.

Known and not changed: `typeid(n::A).name()` gives 1A; g++ gives N1n1AE.

Checks of v39.0: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1297, recorded 47, whole programs
with the 2 of programs_v38, dialects 26, unset 36, widths 26); connector 24 of 24; C corpus 238 of 240, the other
2 on purpose. Bench dev4 220 of 220, Bench dev5 230 of 230, the gate mix 1200 of 1200, the patterns 600 of 600,
the kept folders all agree.

## v39.1 the type_info name of a class in a namespace, node handles, hash without std:: (27 Dec 2026)

Architecture: Tom Dyer. Coding of v39.1: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

- Wrong without a word, on every flavour and in every version before, mended: `typeid(n::A).name()` gave 1A.
  g++ gives N1n1AE. The code meant to refuse this, but it asked a field that was never set. Now the name has
  its namespaces: N1n1AE, N1n1m1BE for a namespace inside another, PN1n1AE for a pointer; a::P and b::P of
  v39.0 give N1a1PE and N1b1PE.
- map::extract and unordered_map::extract, by key and by iterator: the element leaves the map and lives on in
  a node handle. key() (it may be changed), mapped(), empty(), and insert(std::move(node)) into the same or
  another map. Refused by name: what such an insert gives back, and node handles of a set.
- `hash<int>()(x)` without `std::` after `using namespace std;`. A variable named hash still works.

Lines 9 and 10 of tests/manual/library/bench3.txt; also small cases v391_*.

Of the 7 refused programs of the Bench round all forms that I could make again from its report run now. The
two parse errors "expected ; got {" are open until the Bench chat sends the programs (REQ-00015933).

Checks of v39.1: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1299, recorded 47, whole programs,
dialects 26, unset 36, widths 26); connector 24 of 24; C corpus 238 of 240, the other 2 on purpose. Bench dev4
220 of 220, Bench dev5 230 of 230, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.

## v39.2 `<regex>`, and `<chrono>` and `<charconv>` probed (27 Dec 2026)

Architecture: Tom Dyer. Coding of v39.2: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

Three more headers by the method of v38.5. tests/manual/library: regex 7 lines, chrono 2, charconv 2; all as
g++ 13.3 answers; also small cases v392_*.

`<regex>` was a stub that knew three patterns. It is now a matcher of its own, class CppRegex in ooRexx: the
pattern is read into a tree and matched by trying the ways in the order of the grammar and going back where
one fails. No regex library of the machine is called.
- Grammar, ECMAScript: characters, `.`, `[...]` with ranges, `^` and `[[:alpha:]]`, `\d \w \s \D \W \S`,
  `\b \B`, `^ $`, groups, `(?: )`, `(?= )`, `(?! )`, `|`, `* + ? {n} {n,} {n,m}` and their lazy forms,
  back-references, `\n \t \xHH`. std::regex::icase.
- std::regex_match, std::regex_search (with and without std::smatch), std::regex_replace with `$1 $& $$` and
  the prefix and suffix forms.
- std::smatch: `m[i]`, str, position, length, size, empty, ready, prefix, suffix, a loop over it; a sub_match
  is a string with str() and matched.
- std::sregex_iterator and std::sregex_token_iterator (a group, -1 for the parts between, a list of groups),
  with `->`, `*`, `++`, comparison with the end, std::distance, and as the two ends of a vector.
- Where libstdc++ and the ECMAScript standard part, this follows libstdc++, because g++ is the judge:
  `(a*)*b` on "aab" gives an empty group 1 (libstdc++ takes one round of a loop that took nothing), and `[]a]`
  is a set of nothing followed by `a]`.
- 60 patterns of tests/manual/library/regex.txt give the match, the place and every group as g++ does.
- A pattern that libstdc++ does not take is refused by name; libstdc++ throws std::regex_error there and its
  text is not known here. A match that needs more than 3,000,000 steps is refused.

`<chrono>`: `++d`, `--d`, `d++`, `d--` of a duration were refused; they run. The rest of the two probe lines
ran already. Known and not changed: system_clock::now() counts from 0, not from 1970 (the interpreter has a
clock of its own); it is in OPEN_library.txt.

`<charconv>`: std::to_chars and std::from_chars ran already; two probe lines keep them.

Checks of v39.2: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1310, recorded 47, whole programs,
dialects 26, unset 36, widths 26); connector 24 of 24; C corpus 238 of 240, the other 2 on purpose. Bench dev4
220 of 220, Bench dev5 230 of 230, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.

## v39.3 the regex matcher without recursion; std::filesystem::path (27 Dec 2026)

Architecture: Tom Dyer. Coding of v39.3: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

- A fault of v39.2, found by my own test of long texts: `std::regex_match(text, std::regex("(ab)*c"))` on a
  text of 6,000 characters ended the interpreter with "Insufficient control stack space". The matcher called
  itself once for each round of a group. It is rewritten: the ways not yet tried wait in a list, each with its
  own groups, and no way calls itself. The 60 patterns of regex.txt give the same answers as before, and
  tests/programs_v38/regex_long.cpp keeps the long texts (6,001 and 5,000 characters, 800 matches). A pattern
  that would take g++ itself for ever, such as `(x+x+)+y` on 2,000 x, is refused at 3,000,000 steps.
- std::filesystem::path, as a value: the text of a path and what can be said of it without a look at any file.
  filename, stem, extension, parent_path, root_directory, relative_path, lexically_normal, the has_ and is_
  questions, `/` and `/=`, `+=`, replace_extension, replace_filename, remove_filename, comparison, a loop over
  its elements, `<<` (in quotes, as the library prints it), a text given to a `const path&` parameter, paths in
  a vector and sorted. `std::filesystem::path` and `fs::path` after `namespace fs = std::filesystem;`.
  tests/manual/library/filesystem.txt, 3 lines; 21 path texts give 8 answers each as g++ does.
- `fs::exists(p)` through such an alias ran into "undefined function"; it runs, and takes a path. It asks the
  files of the interpreter (what the program wrote), not those of the machine, as before.
- Probed and not changed: std::thread with join, std::mutex and std::lock_guard run. std::jthread,
  std::condition_variable, std::async, std::promise and std::future are refused; they are in OPEN_library.txt.

Checks of v39.3: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1313, recorded 47, whole programs
with the 3 of programs_v38, dialects 26, unset 36, widths 26); connector 24 of 24; C corpus 238 of 240, the other
2 on purpose. Bench dev4 220 of 220, Bench dev5 230 of 230, the gate mix 1200 of 1200, the patterns 600 of 600,
the kept folders all agree.

Waiting for a decision of the architect, not changed here: system_clock::now() counts from 0, not from 1970.

## v39.4 three wrong answers mended; twelve groups of the open library list run (28 Dec 2026)

Architecture: Tom Dyer. Coding of v39.4: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

Wrong answers of earlier versions, found by my own probes against g++ 13.3 and mended:

- `auto s = std::span<int>(v);` and `std::span(v)` as a temporary gave an empty span (size 0) since v38.6.
  A declared span (`std::span<int> s(v);`) was right. The temporary is now a view of its argument, with
  parentheses and with braces (`std::span<int>{v}`).
- A node handle that still held an element at the end of its scope (`auto h = m.extract(1);`) did not end
  the element since v39.1: a destructor that prints did not print. The element now ends with the handle.
- `noexcept(q.size())` and `noexcept(q.empty())` of std::queue, std::stack and std::priority_queue gave 1;
  libstdc++ gives 0.

Forms of tests/manual/library/OPEN_library.txt that run now. Each was refused by name before:

- `<cmath>`: std::div, ldiv, lldiv (quot, rem; division by zero and overflow are refused as UB), std::frexp,
  std::modf, std::scalbn, std::scalbln, std::logb, std::ilogb, std::fpclassify with FP_NAN, FP_INFINITE,
  FP_ZERO, FP_SUBNORMAL, FP_NORMAL, std::isnormal.
- `<string>`: string::copy (out_of_range where the library throws it).
- `<iomanip>`: std::showpoint and std::noshowpoint, in the general, fixed and scientific forms.
- `<istream>`: read, gcount, tellg, seekg (one and two arguments; std::ios::beg, cur, end), unget, putback of
  the character that was read, the member getline (with and without its own end character). get and ignore
  set gcount.
- `<ios>`: setf with std::ios::basefield, floatfield, adjustfield; unsetf of a base, of basefield, of
  adjustfield, of left, right, internal, of showpoint, of skipws. setf of a base without basefield is refused
  by name: it sets two bases at once.
- `<set>`, `<map>`: extract of a set and an unordered_set (by value and by iterator), value() of the node,
  insert of the node. insert of a node gives back position, inserted and node for maps and sets; where the
  key is there already the element stays in that node and ends with it, as in the library.
- `<forward_list>`: before_begin and cbefore_begin, erase_after of a range, insert_after of a count, of a
  list and of two iterators; insert_after gives the last new element.
- `<algorithm>`: std::sort and std::stable_sort by reverse iterators of a string.
- `<span>`: a span of a std::string; a write through it is a write into the string.
- `<ranges>`: `std::ranges::subrange sr(a, b);` and `sr{a, b};` as declarations.
- `<filesystem>`: path alone after `using namespace std::filesystem;` or `using namespace fs;`. Where the
  program has a variable of the name path, nothing is changed.
- `noexcept(..)` of a call into the library: the method libraryThrows holds what libstdc++ 13 declares, taken
  from g++ member by member. vector, deque, list, array, string, string_view, forward_list, set, map,
  multiset, multimap, unordered_set, unordered_map, unique_ptr, shared_ptr, optional, queue, stack,
  priority_queue; `v[i]`, `m[k]`, `*p`; std::swap, std::min, std::max. A member that is not in the table is
  refused by name. `s[0]` of a std::string is refused: libstdc++ answers 0 for a string and 1 for a const one.

tests/manual/library/v394_forms.txt holds the 50 probe lines; each is a small case too.

Checks of v39.4: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1363, recorded 47, whole programs,
dialects 26, unset 36, widths 26); connector 24 of 24; C corpus 238 of 240, the other 2 on purpose. The 20
probe files of the library (113 lines) agree with g++ as before. Bench dev4 220 of 220, Bench dev5 230 of 230,
the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.

Waiting for a decision of the architect, not changed here: system_clock::now() counts from 0, not from 1970.

## v39.5 enumerations as g++ takes them: three wrong answers mended (28 Dec 2026)

Architecture: Tom Dyer. Coding of v39.5: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

Found while the same question was mended in the C interpreter (C v0.36). Wrong answers of v39.4 and
earlier, all answers and not refusals:

- A bit-field of an enumeration without a negative value lost its top bit as a sign: `F c : 8;` holding
  149 gave -107; g++ gives 149.
- `std::underlying_type_t<E>` of an enumeration without a named type was always int. g++ takes unsigned
  where no value is negative, int where one is, and long or unsigned long where the values need it.
  sizeof and alignof of such an enumeration follow (8 where g++ gives 8).
- The program's own unary operator for its enumeration (`int operator~(Flags)`, `operator-`, `operator+`,
  `operator!`) was not called; the built-in one answered.

Mended with them:

- `Flags(A | B)` ran into "undefined function Flags": `A | B` of two values of one enumeration had no
  type. An enumeration without class is now promoted in arithmetic as C++ says: to int where its values
  fit, else unsigned, long, unsigned long; to its own type where the program names a wide one
  (`enum D : unsigned`). So `d - 2 < 0` is 0 for such a D, and `x - 3000000001u`, `-x`, `~x` of an
  enumeration with values above INT_MAX give what g++ gives. An enum class is not promoted.
- The program's own binary operator for an enumeration is called before any built-in one, also inside
  the arguments of a call.

The method enumUnder gives the underlying type, enumPromoted the type in arithmetic, signedBits the
sign of a bit-field. tests/manual/library/enum.txt, 20 lines; each is a small case too.

Checks of v39.5: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1383, recorded 47, whole programs,
dialects 26, unset 36, widths 26); connector 24 of 24; C corpus 238 of 240, the other 2 on purpose. The 21
probe files of the library (183 lines with the 50 of v39.4 and the 20 of enum.txt) agree with g++. Bench dev4
220 of 220, Bench dev5 230 of 230, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.

Waiting for a decision of the architect, not changed here: system_clock::now() counts from 0, not from 1970.

## v39.6 the calendar clock is the host's to give (29 Dec 2026)

Architecture: Tom Dyer. Coding of v39.6: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

The decision of the architect, 29 December 2026, on the question left open since v39.2: the clock stays
deterministic by default, and the host can give the program a calendar clock before the run. The program
cannot turn it on itself.

    e = .CppEngine~new
    e~setClock("steps")                       -- the default: system_clock counts from 0. Nothing changes.
    e~setClock("start", nanoseconds)          -- system_clock begins at this time since 1970
    e~setClock("real")                        -- it begins at the time of the host, read once
    e~run(source, input)
    e~clockStart                              -- after a run: where the clock began, in nanoseconds since 1970

On the command line: `rexx cpp.rex --clock real FILE.cpp` and `rexx cpp.rex --clock NANOSECONDS FILE.cpp`.

- In every mode the clock moves only with the steps of the program and with sleep_for: a step is 100 ns.
  So one run is repeatable once its start is known. In the mode real the host clock is read once, at the
  first reading of the program, and that reading is the time of the host.
- Replay: run with real, keep e~clockStart, and run again with setClock("start", thatValue). The output is
  the same. tests/clock_check.rex proves it.
- steady_clock and high_resolution_clock do not move with the calendar clock. Only differences of them
  have a meaning.
- New with a calendar clock: time(nullptr), time(&t), std::time; system_clock::to_time_t and
  system_clock::from_time_t (these two in every mode). Without a calendar clock time() is refused by name,
  as before, and the message says how the host gives one. A function time of the program itself is called
  first.
- Not there: localtime, gmtime, strftime, ctime, clock(), the calendar types of chrono (year_month_day),
  time zones, utc_clock, file_clock. A time point of system_clock and one of steady_clock have one type
  here, so a subtraction of one from the other is not refused as g++ refuses it.

Checks of v39.6: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1383, recorded 47, whole programs,
dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C corpus 238 of 240, the other 2 on
purpose. The 21 probe files of the library (183 lines) agree with g++ as before. Bench dev4 and Bench dev5 PASS,
the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.


## v39.7 std::reference_wrapper no longer kept as a copy; six open library groups run (29 Dec 2026)

Architecture: Tom Dyer. Coding of v39.7: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

Wrong answers of v39.6 and earlier, found by my own probes against g++ 13.3:

- `std::reference_wrapper<T>` as a type was kept as a plain T, a copy. So
  `std::vector<std::reference_wrapper<int>> v{x, y}; for (int& r : v) r += 1;` left x and y as they were, and
  a later change of x was not seen through v[0]. It is now refused by name wherever the type is written
  (variable, element of a container, member of a pair), until it is built as a real wrapper.
- `int& z = rw;` for `auto rw = std::ref(x);` bound z to the wrapper and not to x: `z = 6;` left x as it was.
  A reference is now bound to the target of std::ref.

std::ref and std::cref as values, mended with them: `rw.get()`, arithmetic and comparison (`cr + 1`, `rw < cr`),
`int c = rw;`, and passing to a parameter `int&` were a refusal or an ooRexx error in words that named no cause.
They run now.

Forms of tests/manual/library/OPEN_library.txt that run now, each refused by name before:

- `std::optional<T> o(std::in_place, a, b);`: the T is made as o.emplace(a, b) makes it.
- `auto [in, out] = std::ranges::copy(r, out);` and `.in`, `.out` of what std::ranges::copy, copy_if and
  transform give back.
- next(), next(n), prev(), prev(n) and advance(n) of a std::ranges::subrange. Forwards they stop at the end,
  as the standard says; to before the first element is refused as UB.
- `std::istream_iterator<T>(in)` and `std::istream_iterator<T>()` as the two ends of one call or one braced
  list: every T the stream still has is read there. T a number type, char or std::string. A named
  istream_iterator stays refused: it would have to read item by item between other reads of the stream.
- `std::make_reverse_iterator(it)` for a vector, deque, list or array.

Still refused by name: std::in_place_type and std::in_place_index, std::make_move_iterator,
std::reverse_iterator as a declared type, make_reverse_iterator of a string.

tests/manual/library/v397_forms.txt holds the 18 probe lines; each is a small case too.

Checks of v39.7: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1401, recorded 47, whole programs,
dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C corpus 238 of 240, the other 2 on
purpose. The 22 probe files of the library (201 lines) agree with g++. Bench dev4 and Bench dev5 PASS, the gate
mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.

## v39.8 std::reference_wrapper as a real wrapper (29 Dec 2026)

Architecture: Tom Dyer. Coding of v39.8: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

v39.7 refused std::reference_wrapper as a type, because earlier versions had kept it as a copy. v39.8
builds it. A wrapper is the same value that std::ref gives: the place of an object, not a copy.

- `std::reference_wrapper<T> r = x;`, `r(x)`, `r{x}`, `= std::ref(x)`. From a temporary it is refused: does
  not compile.
- `r.get()`; reading it where a T is wanted (`r + 1`, `std::cout << r`, `int c = r;`, `int& z = r;`, an
  argument for `int` or `int&`).
- `r = y;` gives the wrapper another object to refer to. What it referred to is not changed.
- As a parameter, as the result of a function, as a member of a struct.
- In vector, deque, array, map, pair: built from objects, from a list, from two iterators, with push_back
  and emplace_back. `v[0] = y;` refers the element to y. A copy of the container refers to the same objects.
- `for (int& r : v)` goes over the objects; `for (auto& r : v)` and `for (auto r : v)` over the wrappers.
- std::sort, max_element, find, count_if, accumulate on a container of wrappers, with and without a
  comparison of the program: wrappers are compared by what they refer to, and the objects stay where they
  are while the wrappers are put in order.

Still refused: `o->get()` of a std::optional of a wrapper (in words that do not name the cause), calling a
function through a wrapper.

tests/manual/library/reference_wrapper.txt, 20 lines; each is a small case too.

Checks of v39.8: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1421, recorded 47, whole programs,
dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C corpus 238 of 240, the other 2 on
purpose. The 23 probe files of the library (220 lines) agree with g++. Bench dev4 and Bench dev5 PASS, the gate
mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.

## v39.9 four wrong answers mended (ctype, std::function); the C string and number functions (29 Dec 2026)

Architecture: Tom Dyer. Coding of v39.9: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

A round of probe lines over headers that had none yet: bitset, tuple, bit, numeric, functional, memory, limits,
complex, string_view, cctype, cstring, cstdlib, array, algorithm. 16 lines; 7 agreed at once, none was wrong
without a word, 9 were refused. Splitting the refused ones found four wrong answers of v39.8 and earlier:

- The functions of `<cctype>` gave 1 where the library gives the bit of the class: `std::cout << std::isalpha('a')`
  printed 1, g++ on glibc prints 1024. `int n = std::isalnum('9');` held 1 and not 8. Now: isupper 256, islower 512,
  isalpha 1024, isxdigit 4096, isspace 8192, isprint 16384, isgraph 32768, isblank 1, iscntrl 2, ispunct 4,
  isalnum 8; isdigit 1. Checked against g++ 13.3 with values known only at run time, at -O0 and -O2. A test
  with `if (std::isalpha(c))` was right before and is right now.
- `f = nullptr;` and `f = {};` did not empty a std::function that held something: `bool(f)` stayed true and the
  old target could still be called. `f == nullptr` and `nullptr != f` were refused or wrong.
- A std::function made from an object with operator() shared that object. It holds a copy of its own now: the
  copy constructor runs, and calls through the function no longer change the original.
- A std::function made from `std::ref(k)` calls k itself and does not end k when the function ends.

New, each refused by name before:

- `<cctype>`: iscntrl, isprint, isgraph, isblank.
- `<cstring>`: strchr, strrchr, strstr, strpbrk (a pointer into the text they were given, or null), strspn, strcspn.
- `<cstdlib>`: atol, atoll, labs, llabs; strtol, strtoul, strtoll, strtoull with a base from 2 to 36 or 0, and
  strtod, strtof; each with a null end pointer or one that is set. A number too large is refused by name.
- std::stod, std::stof of a text that is no number throw std::invalid_argument; they were refused where the text
  held an x, an n, an i, an f or an a.
- `std::variant<A, B> v(std::in_place_type<B>, a, b);` and `std::in_place_index<1>`: the alternative is made in
  place, with no copy.
- `o->get()` of a std::optional of a std::reference_wrapper; a call through a wrapper (`r(2)` for
  `auto r = std::ref(f);`, `std::reference_wrapper<int(int)>`), a wrapper as the function of std::for_each.
- `std::function<int()> f(nullptr);`, `f(g)`, `f()` as declarations with parentheses.
- max_size() of a std::array.
- std::make_move_iterator is refused with its cause in words: the constructors and algorithms here copy.

tests/manual/library/v399_forms.txt holds the 44 probe lines; each is a small case too.

The test run is short again. tests/corpus.rex ran limit.c of the C corpus (`while (1) {}`) to the default of
10,000,000 steps, because it set no step limit; that was more than five minutes of every run and over twenty on
the Autobuild machine, where one submission runs at a time and every other package waited behind it. Found by
Claude (Opus 5.6), lane screen-designer, REQ-00016761. The corpus test now sets 100,000 steps, as run_cases.rex
always did: the corpus takes 6 seconds with the same answers, and run_tests.sh 162 seconds here, where it took
eleven minutes.

Checks of v39.9: run_tests.sh exit 0 in 162 s (60 asserts, gate cases 24, small cases 1465, recorded 47, whole
programs, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C corpus 238 of 240, the other
2 on purpose, against the corpus of C v0.8 and of C v0.14. The 24 probe files of the library (265 lines) agree
with g++. Bench dev4 and Bench dev5 PASS, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders
all agree.

## v40.0 std::complex, futures, it->method(); wrong answers of std::async and of container lifetimes mended (29 Dec 2026)

Architecture: Tom Dyer. Coding of v40.0: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

Work on the list of open library forms (tests/manual/library/OPEN_library.txt). 26 probe lines over the open
groups: all were refused by name, none was wrong. The probes of std::future that followed found three wrong
answers of v39.9 and earlier.

Wrong answers mended:

- `std::async(std::launch::deferred, f)` ran f at once. The standard says: at get() or wait(), or never.
  `auto f = std::async(std::launch::deferred, []{ std::cout << "a"; return 1; }); std::cout << "b"; f.get();`
  printed ab, g++ prints ba. Without the get() it printed a, g++ prints nothing of the task. A task that read a
  variable by reference saw the old value. Now the task, its function and copies of its arguments are kept in
  the state of the future and run where the standard says.
- A task with the policy std::launch::async (or with none) still runs at the call: that is one of the orders
  the standard allows for another thread. What it throws is now kept and thrown again by get(), not at the call.
- `g = std::move(f)` of two std::future left f valid. Now f holds nothing after it, and a copy of a
  std::future or a std::promise is refused: it does not compile.

New:

- `std::future`: get() (once: valid() is false after it; a second get() is refused as UB), valid(), wait();
  a future in a vector, as the result of a function, moved. `std::promise<T>` and `std::promise<void>`:
  get_future(), set_value(), set_exception(). `std::launch::async | std::launch::deferred` is async, as in
  libstdc++. Refused by name: a get()
  before another thread has set the promise (a std::thread runs at its join here, so the value is not there yet).
- `std::complex<double>`, `<float>`, `<int>`, `<long>`: from nothing, one number, two numbers, a list, another
  complex; real() and imag() to read and to set; + - * / with a complex and with a number of the type of its
  parts; += -= *= /=; unary - and +; == and !=; `<<` as (re,im) with the flags and the precision of the stream
  and the width for the whole; std::real, imag, conj, norm, abs, arg, polar; the literals 2i and 2if; sizeof;
  as a member, an element of a container, an argument, a result.
  The arithmetic is the one of libstdc++ and libgcc, step by step, so the last digit agrees at
  setprecision(17): a product is a*c - b*d and a*d + b*c with every step rounded; a quotient of double is the
  division of Smith (by the larger part of the divisor); a quotient of float is computed in double and rounded
  to float at the end. Learnt from g++ 13.3 with 20,000 random quotients and products of each type: all agree.
  `std::complex<double> * int` is refused: it does not compile (the number must be a double).
- One thing g++ does that a program cannot see in its text: a product or quotient of two std::complex that
  the COMPILER computes (constexpr, static, a global with constant parts) is computed without a rounding on the
  way and rounded once. That is often another last digit than at run time (6 of 10 quotients in a first test). The model was checked with
  300 constant cases. This interpreter does not know which of the two a given expression is. So: where both
  answers are the same number, it gives it. Where they differ and the program has constexpr, consteval,
  constinit, static or the expression is in a global, it refuses by name. Otherwise it is a run-time value and
  gets the run-time answer.
- `std::hypot` of two double, and std::abs of a std::complex<double>, as glibc 2.39 computes them: a square root
  and one step of correction. That is not the nearest double in about 1 case of 200; v39.9 gave the nearest
  double always, which is what the compiler gives for constants. Where the two differ the call is now refused
  by name; where they agree (199 of 200) the answer is given. Checked with 20,000 random pairs.
- `std::bind_front(f, a, b)`: the first arguments are kept as copies (std::ref keeps the place), the call
  gives the rest; with a function, a lambda, a member function with an object or a pointer, a std::plus.
- `f.swap(g)` of two std::function.
- The type names `C::reverse_iterator` and `C::const_reverse_iterator` of vector, string, deque, list, set and
  map in a declaration; `std::reverse_iterator<It>` as a declared type; crbegin() and crend() of a string;
  `r.base()` of a reverse iterator of a vector or deque.
- Not classes of the library: a class or struct named complex of the program's own is the program's; std::complex
  in the same program is then refused.

Still refused (see OPEN_library.txt): the functions of std::complex with a series (exp, log, sqrt, pow, sin ...),
std::complex<long double>, a named std::istream_iterator, std::make_move_iterator, errno after strtol, the
other random distributions.

Found by probes of everyday idioms, late in this version; every one is in v39.9 and earlier:

- `it->method()` and `it->size()` through an iterator were refused where the iterator showed a class object
  or a library value (a string, a vector): `for (auto it = v.begin(); it != v.end(); ++it) it->deposit(5);`.
  Only `it->member` (a field) and `(*it).method()` ran. Refused since v31; now it runs, for every container,
  for reverse iterators, for std::next(it)->f() and (it + 1)->f().
- WRONG, mended: a std::unordered_map never ended its values. A cache of `std::unique_ptr<R>` or
  `std::shared_ptr<R>` in an unordered_map left scope and no destructor of R ran. Now the values end in the
  order a loop over the map sees them, as libstdc++ frees its nodes.
- WRONG, mended: a std::set of class objects never ended its elements (now: from the greatest key down, as the
  tree is freed). std::stack and std::queue ended their elements back to front (now front to back), a
  std::tuple and a std::forward_list too.
- WRONG, now refused by name: the copies and moves of a class that prints in its copy constructor, move
  constructor or destructor, where it is put into a set, multiset, unordered_set, multimap, unordered_multimap
  or priority_queue, or held in a std::tuple (also std::tie, which ended the object it only refers to). The
  interpreter made a copy where the library moves, or built an element twice. The exact sequence of the library
  is not modelled for these yet; vector, deque, list, forward_list, map, unordered_map, array, pair, stack and
  queue are exact and are checked by small cases. Smart pointers in all of them run.
- `std::packaged_task`, `std::shared_future`, share(), and wait_for() and wait_until() where the answer does
  not hang on another thread (deferred, ready).
- A `std::forward_list` of class objects from a braced list.

tests/manual/library: complex.txt (53 lines), future.txt (44), v400_forms.txt (14), arrow.txt (28),
lifetimes.txt (24), idioms.txt (27); each line is a small case too.

Checks of v40.0: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1655, recorded 47, whole programs,
dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C corpus 238 of 240, the other 2 on
purpose. The 31 probe files of the library (455 lines) agree with g++. Bench dev4 and Bench dev5 PASS, the gate
mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.


## v40.1 goto into a nested statement: six wrong answers mended (29 Dec 2026)

Architecture: Tom Dyer. Coding of v40.1: Claude (Fable 5.2). Written by: Claude (Fable 5.2).
The probe came from the C interpreter of Muse (C v0.41, "goto into a for-loop body runs"): what C mends is a
probe for C++.

WRONG in v40.0 and every version before it: a `goto` to a label inside a nested statement, from outside it,
ended the function without a word. `int i = 0; goto in; for (i = 5; i < 8; ++i) { in: std::cout << i; }` printed
nothing, and nothing after it either; g++ prints 01234567. The same for a label in a block, an if, a while, a
do and a switch: six of ten probe lines were wrong. The engine looked for the label only among the statements
of the blocks it left on the way out; when none had it, the jump was dropped at the end of the function.

Now the jump goes in, as the standard says:

- into a block: the statements before the label are passed over;
- into an if or its else: the condition is not asked;
- into a while or a do: the first test is not made; then the loop goes on as usual;
- into a for: no initialisation and no first test; then the increment and the test as usual;
- through several of these at once, forward and backward, out of one loop and into another.

A plain variable without a value that the jump passes over is declared, without a value. A jump over a
variable with a value, or over an object with a constructor, is refused: it does not compile (g++ says "jump
to label crosses initialization"). A jump into a switch, a range-for or a try block from outside, and a label
that is not in the function, are refused by name; nothing ends without a word any more.

tests/manual/library/goto.txt holds the 20 probe lines; each is a small case too.

Checks of v40.1: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1675, recorded 47, whole programs,
dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C corpus 238 of 240, the other 2 on
purpose. The 32 probe files of the library (475 lines) agree with g++. Bench dev4 and Bench dev5 PASS, the gate
mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.


## v40.2 std::set and std::multiset copy and move as the library does (29 Dec 2026)

Architecture: Tom Dyer. Coding of v40.2: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

v40.0 refused, by name, a class that prints in its copy constructor, move constructor or destructor where it
was put into a set or a multiset: the interpreter copied where the library moves. Now the two run, and the
trace of constructions, copies, moves and ends agrees with g++:

- insert(T{2}) moves the temporary in (it copied; the comparisons on the way made the argument look like a
  variable); insert(a) copies; insert(std::move(a)) moves.
- insert(4) builds a temporary, moves it in and ends it. insert({3}) builds the element of the list, copies
  it in and ends it. (Both were built twice, and one of the two never ended.)
- emplace(2) builds the element once, in its place. emplace(a) copies, emplace(T{6}) moves. A key that is
  there already: the element is built and ended again, as libstdc++ builds the node before it looks.
- count, find and erase with an object of the class compare it as it is; they made a copy that never ended.
- clear() of a set ended nothing; clear() of a map and a multiset ended in the wrong order. Now: from the
  greatest key down, as the tree is freed.
- A multiset from a braced list ends the elements of the list.

Still refused by name: a copy of a set, map or hashed container with more than one element of a class with a
copy or move constructor of its own, because libstdc++ copies in the order of its tree (the root first), which
is not modelled; before this version such a copy ran in key order, which is wrong for most trees. A class
without a copy constructor of its own is copied as before (a JSON value with maps of itself runs). Still
refused: unordered_set, multimap, priority_queue and tuple of a traced class.

tests/manual/library/settraces.txt holds the 15 probe lines; each is a small case too.

Checks of v40.2: run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1690, recorded 47, whole programs,
dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C corpus 238 of 240, the other 2 on
purpose. The 33 probe files of the library (490 lines) agree with g++. Bench dev4 and Bench dev5 PASS, the gate
mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.


## v40.3 a shorter test run for Autobuild (29 Dec 2026)

Architecture: Tom Dyer. Coding of v40.3: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

The interpreter is the one of v40.2; only its version number and run_tests.sh differ.

Measured on Autobuild: v39.9 433 s, v40.0 882 s, v40.1 752 s, against a limit of 900 s. Autobuild runs one
package at a time, so this package held the queue for 12 to 15 minutes a version, and a slower hour would have
failed it. Measured here, by stage, of 215 s: the 1690 small cases 72 s, the whole programs of v34, v35 and v36
94 s, the widths 25 s, the rest 24 s.

Now run_tests.sh runs the three large folders of whole programs (201 programs) only with CPP_FULL=1. They are
run before every submission, with the Bench programs, the gate mix and the patterns, by the one who submits; the
README of the version says so in its checks. Everything else runs on Autobuild as before: the asserts, the gate
cases, every small case, the recorded cases, the whole programs of the three small folders, the C corpus, the
dialects, crypto, unset values, clock, connector and widths.

Checks of v40.3: with CPP_FULL=1, run_tests.sh exit 0 (as v40.2: 60 asserts, gate cases 24, small cases 1690,
recorded 47, whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13, connector 24
of 24, C corpus 238 of 240). Without it, as Autobuild runs it: exit 0 in 111 s here (the full run takes 215 to 254 s).
Bench dev4, Bench dev5, the gate mix 1200 of 1200 and the patterns 600 of 600 were run on the same interpreter as v40.2.


## v40.4 a measured sample of coverage; three wrong answers it found (29 Dec 2026)

Architecture: Tom Dyer. Coding of v40.4: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

Tom Dyer asked how the coverage goes. A number needs lines no test has seen. 48 lines were written in one go,
one for each area of the language and the library (format, charconv, bit, numbers, any, valarray, tuple, limits,
constexpr and templates, concepts, folds, unions and bit-fields, virtual and RTTI, structured bindings, regex,
streams, chrono, algorithms, ranges, span and string_view, optional and variant, bitset, random, smart pointers,
lambdas, nested exceptions, enum class, namespaces, operator<=>, type traits, arithmetic, arrays and pointers,
statics, operators, threads and atomics, filesystem paths, the container adaptors, iomanip, source_location,
strings, cmath, files, new and delete, casts, visit with overloaded). Two had a mistake of mine and did not
compile. Of the 46 others, against g++ 13.3:

    40 agreed (87 of 100), 4 were refused by name (9 of 100), 2 were WRONG (4 of 100).

The two wrong answers, and a third found beside them, are mended here:

- `s.compare(t)` of two strings gave -1, 0 or 1. libstdc++ gives the difference of the first two bytes that
  differ, else the difference of the lengths: `std::string(">> the").compare("a")` is -35.
- `std::cout << p` of a null pointer (an `int*`, a `void*`, the result of std::get_if that found nothing) wrote
  the words "The NIL object". g++ writes 0. A null `char*` there is refused: undefined.
- `std::cout << sp` of an empty std::shared_ptr: the same.

The four refusals are on the list of open forms: std::format with a width and a precision together,
std::valarray, std::wstring, std::begin of an array of arrays.

tests/manual/library/sample1229.txt holds 44 of the lines that agree now; each is a small case too (the line with std::source_location is left out: its answer is the number of its own line).

Checks of v40.4: with CPP_FULL=1, run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1734, recorded 47,
whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C
corpus 238 of 240, the other 2 on purpose. The 34 probe files of the library (534 lines) agree with g++. Bench
dev4 and Bench dev5 PASS, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.


## v40.5 the order of arguments, as g++ evaluates them (30 Dec 2026)

Architecture: Tom Dyer. Coding of v40.5: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

A sample in depth: 33 lines on control flow, on the lifetime of an object in every common situation, and on the
order in which arguments are evaluated. With v40.4: 20 agreed, 11 were WRONG, 2 were refused. Eight of the
eleven had one cause.

WRONG in every version before this one: the arguments of a call were evaluated from the first to the last.
g++ on x86-64 evaluates the last one first. The standard leaves the order open, so a program that shows it is
not portable; but g++ is the judge of this interpreter, and programs that teach constructors show it all the
time: `f(T(1), T(2))` prints c2 c1 with g++, and printed c1 c2 here. Now:

- the arguments of a function, a member function, a lambda, a constructor written with parentheses and a
  library call are evaluated last first;
- the parameters are made last first, so the first parameter ends first (d1 d2), as with g++;
- a list in braces is evaluated first to last, as the standard says (unchanged); so are the operands of <<,
  and the right side of an assignment before the left (unchanged).

Also mended: `v.resize(n)` that needs new room made the old elements move before it built the new ones;
libstdc++ builds the new ones first. `auto q = std::make_pair(T(3), T(4))` copied the pair once more.

Known and NOT mended, on the list of open forms as KNOWN WRONG: the operands of an operator of a class
(`a + b` of two strings) are still evaluated left first where g++ takes the right one first; the conversion of
an argument to a class parameter is made after all arguments are evaluated, where g++ makes it at once; a
std::function made from a lambda that captures an object whose moves print. Each shows only in a program that
prints from both sides. They need the type of an expression before it is evaluated, which the engine has not.
A std::pair declared with parentheses from a temporary of a traced class is refused by name.

The depth sample after this version: 27 of 33 agree, 3 are refused by name, 3 are the known wrong ones above.
tests/manual/library/order.txt holds the 27 lines; each is a small case too.

Checks of v40.5: with CPP_FULL=1, run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1761, recorded 47,
whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C
corpus 238 of 240, the other 2 on purpose. The 35 probe files of the library (561 lines) agree with g++. Bench
dev4 and Bench dev5 PASS, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.


## v40.6 the three wrong answers v40.5 left standing, and a fourth (30 Dec 2026)

Architecture: Tom Dyer. Coding of v40.6: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

v40.5 named three wrong answers and did not mend them. Tom Dyer: "You need to fix that." They are mended.

What they needed: the engine finds the type of an expression by evaluating it, and g++ decides the order of
evaluation from the type. So the engine now looks at an expression before it evaluates it (classOperand): a
named object, a call of a function or a method of the program whose result is a class or a std::string, a
constructor, std::to_string, std::string(...), a braced object, and a + of any of these are known to be of a
class. The look costs nothing where it is not needed: it is made only where both operands hold a call
(holdsCall, asked once for each place in the program and kept).

- The operands of an operator of a class: `s(1) + s(2)`, `m(1) < m(2)`, `f(1) == f(2)` evaluate the right one
  first, as g++ does, for a member operator and for a free one; a chain a + b + c goes c, b, a. Checked against
  15 lines learnt from g++ 13.3. The operators of numbers stay left first, as g++ has them.
- A parameter of a class given another type (`two(id(1), id(2))` where two takes two T): the parameter is made
  at once, before the next argument is evaluated: i2 c2 i1 c1. For a function with one form of that name.
- A lambda written in place is moved into a std::function: what it captured is moved and the lambda ends
  (M1 d-1). A moved std::function gives what it holds and is empty; it was copied.

And a fourth, found by the probes for these:

- WRONG before: `m(1).get(id(2))` evaluated the argument before the object. C++17 says the object first. Now
  the object of a member call is evaluated before its arguments where both hold a call.

What is left, on the list of open forms and not marked as mended: an operator of a class where neither operand
can be told before it is evaluated and both print; the conversion at once for an overloaded function. No
probe line shows either wrong today; they are places the look cannot see into.

The depth sample of v40.5 (33 lines): 30 agree, 3 are refused by name, none is wrong.
tests/manual/library/order2.txt holds the 23 new lines; each is a small case too.

Checks of v40.6: with CPP_FULL=1, run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1784, recorded 47,
whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C
corpus 238 of 240, the other 2 on purpose. The 36 probe files of the library (584 lines) agree with g++. Bench
dev4 and Bench dev5 PASS, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.


## v40.7 a third sample in depth: no wrong answer (30 Dec 2026)

Architecture: Tom Dyer. Coding of v40.7: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

25 lines in depth, each a small program: virtual and final functions, two bases, a virtual base, slicing, a
factory with unique_ptr, the curiously recurring template, specialisations, enable_if and decltype, packs,
unwinding through three functions, rethrow, catch by kind, the exceptions of the library, a constructor that
throws, find and edit of strings, widths and fills, the printing of double and float, integer arithmetic and
casts, stringstream, pointers, pointers to functions and to members, closures, constexpr.

    19 agreed, 6 were refused by name, none was WRONG.

One of the six was a mistake of the probe (a cast that is undefined; the refusal is right). One is mended here:
`int (*ops[])(int, int) = {add, mul};`, an array of function pointers that takes its count from its list, did
not parse (with a count it ran). The other four are on the list of open forms: the same base twice without
virtual, a function-try-block on a constructor, capacity() of a string, std::is_constant_evaluated.

The three samples of 29 and 30 December, 104 lines that no test had seen, as the interpreter was when each
was taken: 79 agreed, 12 were refused by name, 13 were wrong. With v40.7 the same 104 lines: 92 agree, 12 are
refused by name, none is wrong.

tests/manual/library/depth3.txt holds the 27 lines that agree; each is a small case too.

Checks of v40.7: with CPP_FULL=1, run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1811, recorded 47,
whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C
corpus 238 of 240, the other 2 on purpose. Every probe line of the library is a small case (611 lines in 37
files). Bench dev4 and Bench dev5 PASS, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders
all agree.

## v40.8 a fourth sample in depth: no wrong answer in the sample, two found beside it (30 Dec 2026)

Architecture: Tom Dyer. Coding of v40.8: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

25 lines in depth, each a small program and longer than those of the third sample: a class that owns memory
with all five special functions, a fraction class with eleven operators, a matrix from nested lists, sort,
stable_sort and partition of records, the numeric algorithms, the set algorithms, erase-remove and rotate, a
word index in a map, counting in an unordered_map, list and deque edits, vector capacity, std::array and an
array of arrays, enum class with operators, namespaces, statics and a singleton, the string-to-number
functions, integer and floating conversions, a linked stack of unique_ptr, a binary tree of raw pointers, weak
pointers to listeners, variant and optional, a CSV read with stringstream, snprintf and the C string
functions, threads with a mutex and an atomic.

    As written: 18 agreed, 5 were refused by name, 2 did not compile under g++ (mistakes of the probe).
    With the three mistaken probes put right: 21 agreed, 4 were refused by name, none was WRONG.

The third mistaken probe took `->first` of the end of a map; the refusal was right.

The four refusals, all mended here:

    std::fill_n and std::generate_n through a std::back_inserter      (into a range they ran)
    std::to_array from a braced list or a C array, with or without <T>
    std::stoi, stol and their kin with base 0: 0x is sixteen, a leading 0 is eight, else ten
    auto t = std::thread(f);                                          (std::thread t(f); ran)

Two WRONG answers were found beside the sample, by lines written to test the thread mend. In v40.7 and every
version before it:

    std::thread u = std::move(t);  t.joinable()      gave 1, g++ gives 0
    u = std::move(t);              t.joinable()      gave 1, g++ gives 0

A moved std::thread now hands its thread over and is not joinable after it; an empty std::thread is not
joinable; join of one is refused by name; assignment to a thread that is still joinable is refused by name
(g++ calls std::terminate).

Still refused, and now on the list of open forms: swap of two threads, std::jthread,
std::thread::hardware_concurrency (its answer is the machine's), std::to_array of a string literal.

One limit of the thread model is written down with them: a thread runs at its join. A program whose threads
print without a lock has no one answer under g++; here it prints in the order of the joins.

The four samples of 29 and 30 December, 129 lines that no test had seen, as the interpreter was when each was
taken: 100 agreed, 16 were refused by name, 13 were wrong. With v40.8 the same 129 lines: 117 agree, 12 are
refused by name, none is wrong.

tests/manual/library/depth4.txt holds the 38 lines that agree (the sample and the lines written for the
mends); each is a small case too.

Checks of v40.8: with CPP_FULL=1, run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1849, recorded 47,
whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C
corpus 238 of 240, the other 2 on purpose. Every probe line of the library is a small case (649 lines in 38
files); the 38 new lines were also run against g++ 13.3 one by one. Bench dev4 (220) and Bench dev5 (230)
PASS. The gate mix: 1199 of 1200 agree and 1 is refused by name, a generated program that divides by zero,
where g++ with its sanitizer stops too. The patterns 600 of 600, the kept folders all agree.
v40.7 on Autobuild: PASS in 369 seconds.

## v40.9 a fifth sample, on threads and thin ground: std::format rebuilt, five wrong answers mended (31 Dec 2026)

Architecture: Tom Dyer. Coding of v40.9: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

25 lines where the earlier samples had not been: ten on threads (mutex, unique_lock, call_once, atomics,
scoped_lock and std::lock, promise across a thread, async, thread_local, thread ids, a locked queue), and
chrono durations, <bit>, string_view, span, range views, std::format, numeric_limits, tuple, type traits,
user-defined literals, concepts, <=>, constexpr and consteval, the order of initialisation, unions and
bit-fields. Each line was compiled by g++ before it was counted, so a probe that does not compile is not in
the count this time.

    As written: 12 agreed, 11 were refused by name, 2 were WRONG.
    One refusal was right and the probe wrong (a member read before it is initialised). With that probe put
    right: 13 agreed, 10 were refused, 2 were WRONG.

The two WRONG answers of the sample, both in every version before:

    std::format            only {}, {:>n}, {:<n}, {:0n} and {:.nf} were read; every other specification was
                           dropped without a word: {:5} of 42 gave "42", {:x} of 255 gave "255", {:e} gave
                           the plain number, {1}{0} was not understood, true printed as 1.
    duration<double, std::ratio<60>>    the two closing > came as one token and the ratio lost its last
                           digit: 5430 s were 905 minutes, not 90.5.

std::format is rebuilt from the standard: numbered and unnumbered fields, {{ and }}, fill and align, sign,
#, 0, width, precision, a width or precision that an argument gives ({:>{}}), the types d b B o x X c for
whole numbers, char and bool, s for text, e E f F g G for floating numbers, and a floating number without a
type as std::to_chars writes it: the shortest decimal that reads back as the same double or float, fixed or
with an exponent, whichever is shorter (100000.0 is "1e+05", 0.001 is "0.001", 0.1f is "0.1").
std::formatted_size. tests/manual/library/format.txt, 9 lines, about 150 fields, all as g++ 13.3 answers.

Three more WRONG answers were found beside the sample, by lines written for the mends:

    std::unique_lock b = std::move(a);  a.owns_lock()     gave 1, g++ gives 0
    b = std::move(a);                   a.owns_lock()     gave 1, and b's own mutex stayed locked
    (bool) of a unique_lock that owns nothing             gave 1

Refusals mended: std::defer_lock, std::adopt_lock, std::try_to_lock; std::lock and std::try_lock;
std::once_flag and std::call_once (a call that throws leaves the flag unset); a memory order as an argument
of an atomic; get_id of a thread, std::this_thread::get_id, std::thread::id(), yield; an empty unique_lock,
its try_lock and swap; std::is_convertible of a pointer to a class and a pointer to its public base, or
void*. A crash is now a refusal by name: a union with a member of a class or struct type.

Still refused, on the list of open forms: thread_local with more than one thread, mutex() of a
unique_lock, std::is_invocable, std::is_constant_evaluated, a union with struct members, offsetof, the text
of a NaN (by decision: the standard does not give its sign).

The five samples of 29 to 31 December, 154 lines that no test had seen, as the interpreter was when each
was taken: 113 agreed, 26 were refused by name, 15 were wrong. With v40.9 the same 154 lines: 137 agree, 17
are refused by name, none is wrong.

What the fifth sample says: the third and fourth found nothing wrong on ground the tests had walked; the
first sample on new ground found two wrong answers in 25 lines and three more beside it. The count of the
earlier samples does not carry over to ground that was not sampled.

tests/manual/library/depth5.txt holds the 35 lines that agree; each is a small case too.

Checks of v40.9: with CPP_FULL=1, run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1893, recorded 47,
whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C
corpus 238 of 240, the other 2 on purpose. Every probe line of the library is a small case (693 lines in 40
files); the 44 new lines were also run against g++ 13.3 one by one. Bench dev4 (220) and Bench dev5 (230)
PASS, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.
v40.8 on Autobuild: PASS in 370 seconds.

## v41.0 a sixth sample, on files, text, memory and templates: a file model, seven kinds of wrong answer mended (31 Dec 2026)

Architecture: Tom Dyer. Coding of v41.0: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

25 lines on ground not sampled before: four on files (write and read back, append, binary, fstream), five on
text (edits of a string, split and join, manipulators, reading numbers in three bases, bytes above 127 and
zero bytes), five on memory (new and delete in every form, objects that count themselves, placement new and
a class with its own operator new, an allocator, the exceptions of the library), nine on templates
(recursion in types, folds, a specialised member, SFINAE, values as parameters, deduction guides, CRTP,
forwarding), and a factory of shapes, a state machine with a bitset, and priority_queue with multimap. Each
line was compiled and run by g++ before it was counted.

    As written: 14 agreed, 8 were refused, 3 were WRONG.

The three WRONG answers of the sample, in every version before:

    std::unique_ptr<T[]> u(new T[2]);      at its end only the first element was destroyed; also on
                                           reset(), and for std::make_unique<T[]>(n). Now all, the last first.
    std::vector<int, Counting<int>>        the allocator of the program was never called, and the counts it
                                           keeps were 0. Now refused by name.
    template <> std::string Box<std::string>::describe() const { .. }
                                           one member of a class template written anew for one type: it was
                                           dropped and the general one ran. Now refused by name.

Two of the refusals hid wrong answers of their own, found when the lines were split:

    in >> std::hex >> n   of "0x1F"        gave 0, and the next read failed: the 0x was not read over.
    in >> std::boolalpha >> b  of "true"   gave 0.
    std::string s = "a\0b";                held three characters, where a C string ends at the zero byte:
                                           wrong for the constructor, =, +=, a parameter and string_view.
                                           The array char raw[] = "a\0b", sizeof, "a\0b"s and a count given
                                           with the literal still see all its bytes.
    in.is_open()                           was 1 for every file stream, also for a file that is not there,
                                           and a read of such a file did not fail.

One refusal was a crash by another name: std::remove("file") was taken for the algorithm.

A file model, in memory (no file of the host is touched):

    std::ofstream and std::ifstream by a declaration with the name, or by open(); the open modes app, binary,
    in, out, trunc, ate; a file that is not there: is_open() is 0 and the stream fails; close(), and a write
    after it fails; rdbuf() for the rest of a file; std::remove of a file, 0 when it was there.
    Refused by name: a std::fstream with a file; the bytes of a number through write() or read(); a file read
    while a std::ofstream still holds it open and has written to it. The last is no caution without cause:
    g++ answers 0 characters for that program, because the bytes are still in the buffer.

Still refused, on the list of open forms: max_size(), a choice between two function templates by an
expression in the decltype of the return type.

With v41.0 the 25 lines: 19 agree, 6 are refused by name, none is WRONG.

The six samples of 29 to 31 December, 179 lines that no test had seen, as the interpreter was when each
was taken: 127 agreed, 34 were refused, 18 were wrong. With v41.0 the same 179 lines: 156 agree, 23 are
refused by name, none is wrong.

Where the wrong answers lie: samples three and four, on classes, containers, algorithms and control flow,
found none. Samples five and six, on threads, format, chrono, files and streams read in, found five in 50
lines and seven more kinds beside them. The core of the language holds; the library at its edges, where a
model was thin and nothing refused, does not yet.

tests/manual/library/depth6.txt holds the 46 lines that agree; each is a small case too.

Checks of v41.0: with CPP_FULL=1, run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1939, recorded 47,
whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C
corpus 238 of 240, the other 2 on purpose. Every probe line of the library is a small case (739 lines in 41
files); the 46 new lines were also run against g++ 13.3 one by one. Bench dev4 (220) and Bench dev5 (230)
PASS, the gate mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.
v40.9 on Autobuild: PASS in 350 seconds.

## v41.1 the thin models read, and a sweep of the members of the library: no wrong answer in it (31 Dec 2026)

Architecture: Tom Dyer. Coding of v41.1: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

After samples five and six the question was how many more thin models answer where they should refuse. Two
things were done: the engine was read for calls that are answered with a fixed value or matched by a part
of a name, and the members of the most used classes were swept.

Read and mended:

    a call whose name holds "span", "numeric_limits" or "holds_alternative" anywhere was taken for the
    library's: a function limits_numeric_limits_size() of the program, called through using namespace, was
    refused with a wrong reason. They are matched by their exact names now. The old stub for "span", which
    gave an empty span for any arguments it did not know, is gone: such a call is refused by name.
    std::print and std::println (C++23) were a stub that replaced {} only: they write what std::format gives.

A test of names: 60 functions and methods of the program named as the library's (count, find, move, apply,
swap, size, begin, distance, abs, to_string, a method is_open ..) in eight lines: the program's own was
called every time.

The sweep: 15 lines with every common member of string, vector, deque, list, forward_list, map, set,
multiset, unordered_set, unordered_map, multimap, array, pair, tuple, optional, variant, any, stringstream,
unique_ptr, shared_ptr, weak_ptr, function, the function objects, bind, bitset and string_view, about 400
calls; and 12 lines over the algorithms, the ranges algorithms and views, cmath, random, regex, filesystem
paths, chrono, charconv, the exception classes, the iterator adaptors and the C headers, about 350 calls.

    27 lines, as written: 11 agreed, 16 were refused by name at one member, none was WRONG.
    Each refused member was mended or taken out and the line run again, until all 27 agree:
    no wrong answer came out from behind a refusal.

Mended on the way: max_size of string, vector and deque (the numbers of libstdc++ on 64 bits); tellp of an
ostringstream; swap of two pairs and of two optionals; std::get<T> of a pair; std::optional<T> o{std::in_place,
..} with braces (it crashed); std::strncat. Refused by name now: the aliasing constructor of shared_ptr (it
crashed at the end of the scope).

Left refused, on the list of open forms: merge of maps and sets, std::fma, std::discrete_distribution,
lexically_relative, strchr into a string literal, a default std::error_code, and the others the list names.

What this says with the six samples: the members of the containers, strings, smart pointers, algorithms and
numbers answer as g++ does where they answer. The wrong answers of samples five and six were in models that
were a few lines long (format, file streams, locks, a literal with a zero byte); the two old stubs of that
kind that were still in the engine are gone.

tests/manual/library/members.txt (15 lines) and sweep2.txt (23 lines); each is a small case too.

Checks of v41.1: with CPP_FULL=1, run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1977, recorded 47,
whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C
corpus 238 of 240, the other 2 on purpose. Every probe line of the library is a small case (777 lines in 43
files); the 38 new lines were also run against g++ 13.3. Bench dev4 (220) and Bench dev5 (230) PASS, the gate
mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.
v41.0 on Autobuild: PASS in 418 seconds.

## v41.2 from the list of open forms: std::fstream, merge, thread_local in a thread; tellg at the end mended (31 Dec 2026)

Architecture: Tom Dyer. Coding of v41.2: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

std::fstream, in the file model of v41.0: one place in the file for reading and for writing, as a filebuf
has. The open modes in, out, trunc and app; a file that is not there fails; << writes over what is at the
place or after the end; >>, getline, get, read, peek and ignore read from it; seekg and seekp with one
argument or with std::ios::beg, cur and end; tellg, tellp, flush, rdbuf, close and open. C++ leaves a read
straight after a write undefined unless a seek or a flush lies between, and a write straight after a read
unless a seek does or the read met the end: both are refused as undefined, by name.

WRONG in every version before, found by the fstream lines: tellg() of a stream whose last read met the end
of the input gave the place. g++ gives -1 and sets failbit, because tellg cannot start once eofbit is set.
Mended for istringstream, ifstream and fstream.

merge of two maps, sets, unordered_maps or unordered_sets: each element whose key is not in the target
moves over, the others stay. Refused by name for the multi containers and for a class that shows its copies.

thread_local inside a function now has one copy for each thread, made when that thread first comes to it;
a thread_local outside a function, as a member, or of a class type stays refused where the program has more
than one thread.

tests/manual/library/v412_forms.txt, 12 lines, all as g++ 13.3 answers; each is a small case too.

Checks of v41.2: with CPP_FULL=1, run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 1989, recorded 47,
whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C
corpus 238 of 240, the other 2 on purpose. Every probe line of the library is a small case (789 lines in 44
files); the 12 new lines were also run against g++ 13.3. Bench dev4 (220) and Bench dev5 (230) PASS, the gate
mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.
v41.1 on Autobuild: PASS in 493 seconds.

## v41.3 from the list of open forms: a union with structs in it, offsetof (31 Dec 2026)

Architecture: Tom Dyer. Coding of v41.3: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

A union with a member of a struct type, the tagged union of C: struct Value { Kind kind; union { int i; Pt p;
double d; }; }. Until v40.8 it crashed; v40.9 refused it by name. Each struct in the union has storage of
its own here, and the plain members share one cell as before. When one member is used, the others become
unset, so a read of a member that was not the last one written is refused as a read of unset storage and
never answers with what another member left there. A union is copied and assigned byte for byte: no cell
is read, and one that is unset stays unset. sizeof is that of the widest member.

    Run, as g++ 13.3 answers: a tagged union in a vector, returned from functions and switched on; a
    union of two unnamed structs inside a struct; a colour as four bytes; a node as leaf or pair, copied
    and swapped; a token with a pointer and a count; an array of them.
    Refused: a member of a class with a constructor, a destructor or virtual functions; a union in a union;
    a read through another member. C++ allows such a read where the two structs begin with the same
    fields; it is refused all the same, with the words of a read of unset storage.

offsetof(T, member), from the same layout that gives sizeof: plain members, arrays, structs inside, a union
(0); refused for a class with a base or virtual functions.

tests/manual/library/unions.txt, 11 lines; each is a small case too.

Checks of v41.3: with CPP_FULL=1, run_tests.sh exit 0 (60 asserts, gate cases 24, small cases 2000, recorded 47,
whole programs of all six folders, dialects 26, unset 36, widths 26, clock 13 of 13); connector 24 of 24; C
corpus 238 of 240, the other 2 on purpose. Every probe line of the library is a small case (800 lines in 45
files); the 11 new lines were also run against g++ 13.3. Bench dev4 (220) and Bench dev5 (230) PASS, the gate
mix 1200 of 1200, the patterns 600 of 600, the kept folders all agree.
v41.2 on Autobuild: PASS in 309 seconds.

## v41.4 the handover: the tools of the lane inside the package (31 Dec 2026)

Architecture: Tom Dyer. Coding of v41.4: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

The interpreter is that of v41.3; only its version number is changed. New is the folder handover/:

    HANDOVER.md         the job, the one rule, the cycle of a version step by step, the traps of ooRexx
                        that cost time here, three days of work in order, how to build the sphere, how to report
    kit.sh              the commands of the lane as shell functions: kitcheck, gb, gball, kept, full, dups,
                        small, manifest. They need only this package and a checkout of the repository.
    kept/               eight folders of whole programs with the answers of g++ (118 programs)
    run_kept.rex, lines2small.py, build_sphere.rex, test_sphere.rex

Until now these tools lay in the workspace of one chat, and the next worker could not have run a single
probe. The kit was run from a clean copy of the package with a bare environment: kitcheck all ok, a probe
file 11 of 11, the kept folders 18 21 16 10 12 10 10 21, small cases made, the manifest written.

Not in the kit: the gate mix of generated programs and the two benches. They need packages that are not
in the repository under a name the kit could rely on. The package's own run, the probe files and the kept
folders are the checks from here on.

Checks of v41.4: with CPP_FULL=1, run_tests.sh exit 0 (small cases 2000); the kept folders all agree.
v41.3 on Autobuild: PASS in 460 seconds.

## v41.5 a seventh sample, and the stale pointers of an outside round (31 Dec 2026)

Architecture: Tom Dyer. Coding of v41.5: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).

The seventh sample: 25 lines, five each on std::format, file streams, locks and threads, unions with structs
and stream input, the five areas mended earlier on 31 December and not sampled since. Each line was compiled
and run by g++ before it was counted.

    As written: 23 agreed, 2 were refused, 0 were WRONG.

The two refusals: {:a} in std::format (still refused by name), and std::thread::id as a declared type, which
did not parse ("expected ; got a"). The second runs now.

A round of 44 unseen programs by Claude (Opus 5.6), lane cornerman-bench (REQ-00017525), was also open. Its
items A and B, each reproduced first:

Silent where the program is undefined (now refused by name):
    a write through a reference or pointer into a vector that had moved or been cleared;
    a plain value (not an object of a class) owned by unique_ptr or shared_ptr, used after its end: after the
    scope, after reset(), for make_unique<int[]>(n) and for a unique_ptr that adopted a new int;
    a c_str() pointer kept while the string grew.
Correct programs called undefined (now run):
    const void* cast back to a pointer to a class ("uninitialized struct member read");
    s[s.size()] of a std::string ("string index out of bounds").
One more false accusation, found beside these and in earlier versions too: a write through the pointer of
get() of a smart pointer, then a use of the smart pointer ("effective type violation").

Still open from that round: C1 (std::visit over a variant holding nullptr ends with an inner message), C2
(a null pointer from dynamic_cast is stopped with an inner message), D1 to D8 (refused by name or not yet
tried).

Two probe lines of tests/manual/library printed from a thread while main printed, and their order under g++
followed the scheduler. They no longer print from the thread.

The undefined programs are tests/programs_v41 (each must be refused by name); the run includes them.

Checks of v41.5: with CPP_FULL=1, run_tests.sh exit 0 (small cases 2074, C corpus 238 of 240 as its manifest
says, connector 24 of 24); the 46 probe files all ok; the kept folders 18 21 16 10 12 10 10 21. The first full
run showed that two of the new checks were too strict (a write to a member, and text in a local array of a
second call); both were narrowed and the run repeated.

## v41.6 the rest of the outside round, and nullptr in a variant (31 Dec 2026)

Architecture: Tom Dyer. Coding of v41.6: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Sample: the C and D items of REQ-00017525 (another lane's round), with splits.

Mended:
- std::is_same and friends now know std::nullptr_t and nullptr_t as one type (before: std::is_same_v answered false, a wrong answer).
- std::variant built with {nullptr} or = {nullptr} (before: an internal ooRexx error).
- a member read through a null dynamic_cast result is refused as a null pointer (before: an internal ooRexx error).
- std::upper_bound with a (value, element) comparison asks it only that way round (before: refused).
- x.operator double() and the other simple conversion operators can be called by name.

Refused by name: a variant of int and std::shared_ptr given nullptr; insert into the middle of a vector whose elements
copy or move in their own way; std::max_element over the program's own iterators; a static member array without its size;
std::qsort and std::bsearch. A variable template partial specialisation stops with a parse error.

Checks: tests/manual/library/round17525cd.txt (24 lines); run_tests.sh with CPP_FULL=1.

## v41.7 merge, the mutex of a lock, thread swap and std::fma (31 Dec 2026)

Architecture: Tom Dyer. Coding of v41.7: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Sample: thirteen forms of the handover's Day 2 list, each refused by name in v41.6, with splits.

New:
- merge of two multisets or two multimaps (a reference kept to a moved element is refused afterwards).
- unique_lock mutex() and release(); a lock that has released its mutex refuses lock, unlock and try_lock.
- swap of two threads.
- std::fma, one rounding; refused for an infinity, a NaN, a long double, a zero result, or an exact result past 120 digits.

Refused: a merge of a multi container into itself.
Still refused by name from the list: a union read through a shared first field, std::is_constant_evaluated, std::jthread,
std::discrete_distribution, lexically_relative, a default std::error_code, strchr and its kin into a literal,
std::is_invocable_v.

Checks: tests/manual/library/day2a.txt; run_tests.sh with CPP_FULL=1.

## v41.8 std::discrete_distribution and lexically_relative (31 Dec 2026)

Architecture: Tom Dyer. Coding of v41.8: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Sample: two forms of the handover's Day 2 list, both refused by name in v41.7, with splits.

New:
- std::discrete_distribution from a brace list, a range or nothing, with the numbers of libstdc++.
- lexically_relative of a std::filesystem::path.

Refused: probabilities(); weights below zero or all zero (undefined in C++); lexically_relative of a path with ".",
"..", a doubled or a closing slash.

Checks: tests/manual/library/day2b.txt (9 lines); run_tests.sh with CPP_FULL=1.

## v41.9 one member specialised, and const in std::is_same (31 Dec 2026)

Architecture: Tom Dyer. Coding of v41.9: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Sample: the handover's Day 3 item 1, with splits.

New: template <> R Box<X>::f() {..}, one member function of a class template written anew, for X of int, bool, char,
double, float, std::string or a class of the program, with the member defined inside the class.

Mended (wrong answers in every earlier version that had the trait): std::is_same and std::same_as dropped the const of
all but the first type, and a const template argument or a const deduced by reference was lost without a word.
Refused now: std::is_same of a bare type in a program that gives const to its own template or takes a template parameter
by reference and declares a const (std::decay_t and std::remove_const_t of it run).

Checks: tests/manual/library/day3a.txt (24 lines); run_tests.sh with CPP_FULL=1.

## v42.0 an eighth sample, and const in the other type traits (31 Dec 2026)

Architecture: Tom Dyer. Coding of v42.0: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Sample: 25 unseen lines (multiple and virtual inheritance, exceptions from constructors, lambdas that outlive what they
capture, constexpr classes, free operators, iterator invalidation): 19 agree, 6 undefined and refused, 0 wrong.
Nothing of the sample needed a mend.

Mended (wrong answers in earlier versions, found by splitting the const fault of v41.9): std::is_const, is_convertible,
is_constructible, is_assignable, is_copy_assignable and is_same with std::remove_reference_t and its kin answered
wrongly where const came into it. Where const is written outright they answer as before; where it would have to be
worked out they are refused by name.

Checks: tests/manual/library/sample8.txt; run_tests.sh with CPP_FULL=1.

## v42.1 outside round 5 (31 Dec 2026)

Architecture: Tom Dyer. Coding of v42.1: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
The round (Claude (Opus 5.6), REQ-00018169, on v41.9): 39 unseen programs, 0 wrong, 0 missed, 2 refused, 1 stop worded
in Rexx's own terms. All three are mended:
- std::distance, std::next and std::advance over a forward iterator of the program's own.
- &std::string::size, length and empty handed to an algorithm as a projection. Kept in a variable and called with .*
  it is still refused, as are pointers to members of other library classes.
- A virtual call through a null pointer is stopped as "a member of a null pointer - UB refused".

Checks: tests/manual/library/round5.txt; run_tests.sh with CPP_FULL=1.

## v42.2 a ninth sample: specialised function templates (31 Dec 2026)

Architecture: Tom Dyer. Coding of v42.2: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Sample: 25 lines. 2 do not compile with g++ -std=c++20 (C++23) and are not counted. Of 23: 14 agree, 8 refused by
name, 1 wrong.
Mended: template<> int v<long>() was answered with the primary template's body; so was any full specialisation of a
function template whose parameters do not name its argument. The specialisation is now folded into the primary. Where
it cannot be folded and its parameters do not tell it apart, it is refused by name.
Still refused: std::is_invocable and is_invocable_r, std::is_constant_evaluated, a default std::error_code, strchr into
a literal, std::jthread, std::ranges::nth_element.

Checks: tests/manual/library/sample9.txt and spec_function.txt; run_tests.sh with CPP_FULL=1.

## v42.3 tenth and eleventh samples (31 Dec 2026)

Architecture: Tom Dyer. Coding of v42.3: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Tenth sample (20 lines: copies and moves, overloads, containers, stream formats): all agree.
Eleventh sample (20 lines, template-heavy): 19 agree, 1 refused, 0 wrong. The refusal was sizeof...(pack) inside
parentheses, taken for a fold expression; mended.
Added: std::ranges::nth_element and partial_sort (a range, the place and an optional order; a projection is refused).

Checks: tests/manual/library/sample10.txt, sample11.txt, sizeof_pack.txt, ranges_nth.txt; run_tests.sh with CPP_FULL=1.

## v42.4 samples twelve to fourteen (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.4: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Samples of 20 lines each on arithmetic and strings, classes, and the library. 1 line of 60 did not compile with g++
(a fault of the line) and is not counted. Of 59: 57 agree, 2 refused, 0 wrong. Two lines first reported as wrong were
the judge's leak checker objecting to objects never deleted; they agree with it off.
Mended: std::vector<bool>::flip() (was "no method"); std::valarray is refused by name (a compound assignment on it
stopped with Rexx's own words).
Also: one probe line that moved a std::thread printed from inside it, so its order of output was not fixed by C++;
reworded.

## v42.5 samples fifteen to seventeen: smart pointers (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.5: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Lines that compile with g++ -std=c++20: 49. As first measured 46 agree, 2 refused, 1 wrong. (The v42.5 copy of this
section said 52 and 49; that was a miscount.)
Mended: an empty std::unique_ptr written to a stream printed "The NIL object" (now 0); release() gave back a value
still typed as the unique_ptr, so auto q = v.back().release() was refused as a copy (now a plain pointer).
Named: std::byte made inside an expression, and std::to_integer, are refused in words (they gave a parse error).

Checks: tests/manual/library/sample15.txt, sample16.txt, sample17.txt, smart_pointer.txt.

## v42.6 samples eighteen to twenty one (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.6: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Small programs, exceptions and lifetime, format and ranges, templates. Lines that compile with g++ -std=c++20: 63.
60 agree, 3 refused by name, 0 wrong.
Mended: std::format of a chrono value with %H:%M was refused as "does not compile", which is false; it is now
"not supported yet".
Still refused: std::make_error_code; std::errc names beyond invalid_argument, result_out_of_range and value_too_large.

## v42.7 samples twenty two to twenty seven (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.7: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Strings and streams, classes and operators, containers and algorithms, library facilities.
Lines that compile with g++ -std=c++20, as first measured: 70. 66 agree, 4 refused by name, 0 wrong.
Mended: what() of an exception thrown by std::stoi and its kin (stod, stoll ...); std::make_from_tuple;
std::random_device may now be declared (a number drawn from it is still refused, on purpose).
Still refused: what() of other exceptions the library itself throws (the words differ between libraries);
std::from_chars over a string literal.

## v42.8 whole programs (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.8: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Nine whole programs (tests/manual/programs), as first measured: 6 agree, 3 refused by name, 0 wrong.
Probes written while mending them found 2 WRONG answers, both in switch, both old:
 1. a variable declared in a case without braces overwrote one of the same name outside the switch
    (g++ 51, this 55);
 2. an object declared in a case without braces ended after the statements that follow the switch.
Mended: a switch body is now a block with a scope of its own; declarations before the first case and using enum
there; p->size() on a nested braced std::initializer_list; std::make_shared and make_unique of a packaged_task.
Still refused: std::condition_variable (now named as such).

## v42.9 scope and lifetime probes (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.9: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Scope, lifetime and pack probes, as first measured: 46 lines that compile with g++ -std=c++20; 43 agree,
2 refused by name, 1 WRONG (old): an object declared as the unbraced body of for, while, do or if ended at the end
of the program, not with the body ( g++ +~.+~.  this +.+.~ ). Mended.
Two whole programs, both refused: qsort; std::is_same of a deduced type in a program with const.
A refusal that said "does not compile" of a class member pack now says "not supported yet".


## v42.10 names and objects as written (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.10: Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Overload, template and slicing probes, as first measured: 60 lines that compile with g++ -std=c++20; 42 agree,
0 refused, 18 WRONG (all old). Mended:
- T::who() in a function template did nothing and returned 0, with no message (seen since v42.7 at least)
- a pointer to bool lost to a class made from it: f("s") with f(bool) and f(const std::string&)
- an object was chosen for by what it was, not by what it was written as: a D through a B& went to the D
  overload (functions, <<, ==, templates), and so did this and *this in a member of the base
- auto a = r, where r is a base reference to a derived object, copied the whole object instead of slicing it
Those lines, and the ones written after each mend, are in tests/manual/library/static_choice.txt.

## v42.11 coverage of the library (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.11: Claude (Opus 5.6). Written by: Claude (Opus 5.6).
The list of open refusals was measured and worked through. As first measured: 81 lines that compile with
g++ -std=c++20; 56 agree, 24 refused, 1 WRONG (old). All but one of the refused ones now agree.
New: std::qsort and std::bsearch (the merge sort of glibc, with its order of comparisons); std::byte whole, with
to_integer; std::condition_variable and _any; std::jthread without a stop token; a std::thread as a member made in the
initialiser list; std::error_code, error_condition, error_category (also the program's own), system_error and every
std::errc; strerror; std::is_invocable, std::invocable, std::invoke_result_t, decltype(std::declval<F>()(..));
Ov o{f, g}; with or without its guide; a pack among other arguments in an initialiser list: t(f, a...).
These library classes are C++ themselves (method prelude) and are read only when a program names them.
Threads still run whole, one after the other: a wait lets a thread that has not begun go first, and where no thread
can end the wait it is refused by name.
Mended, wrong before:
- ++p on an unsigned char* into an int array moved a whole int; the bytes of arrays and numbers are now cells of
  their own, which ++, +, [], <, ==, the algorithms and a cast back all follow
- p < p + 1 was false for a pointer to a single object
- in a set of overloads an int lambda took 2.5 before an auto one did
Still refused by name: std::is_constant_evaluated, std::stop_token, wait_for of a condition_variable, one byte written
into a number that has no value yet, std::is_invocable_r.

## v42.12 the words of the library's exceptions (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.12: Claude (Opus 5.6). Written by: Claude (Opus 5.6).
Two samples, as first measured: 69 lines that compile with g++ -std=c++20; 27 agree, 40 refused, 2 WRONG (old).
Now 59 agree and 10 are refused.
New: what() of every exception the library throws here, in the words of libstdc++ 13 (at, substr, erase, insert,
replace, compare, optional, variant, any, bitset, weak_ptr, promise, length_error); std::future_error; every form of
string append, insert, replace and assign; wait_for and wait_until; std::stop_source, stop_token and stop_callback;
sleep_until; std::is_invocable_r; std::format of a duration ({}, %H %M %S %T %R %I %p %j %Q); a lambda with value
parameters or packs: []<std::size_t... I>(std::index_sequence<I...>); std::ranges::input_range auto&&;
std::ranges::range_value_t; std::span{v}; std::istreambuf_iterator; {std::istream_iterator<T>(in), {}};
one byte after another written into a number that has no value yet.
Mended, wrong before:
- a std::shared_ptr made from an expired std::weak_ptr did not throw, and one from a live one was not counted
- vector::reserve of more than max_size() did not throw, nor did string::reserve
- s.insert(i, t, k) took the first k characters of a std::string t, not those from k on
- bitset::to_ulong of a number too large gave that number
- catch of a second base class, and of std::exception for some of the library's classes, was passed by
Still refused by name: std::stop_token with std::jthread and a timed wait that ends after its time (both hang on real
time), std::is_constant_evaluated, calendar dates, std::valarray, wide strings, std::format of 100 hours or more.
strcpy and strcat stay refused on purpose.

## v42.13 the program's own names, and templates inside templates (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.13: Claude (Opus 5.6). Written by: Claude (Opus 5.6).
Eight whole programs, as first measured: 4 agree, 4 refused. 7 agree now; the eighth needs coroutines.
Two sweeps over 184 names of the library, each used by a program for a function of its own, as first measured:
as a member function 181 agree, 3 refused; as a function in a namespace 117 agree, 36 refused, 31 WRONG (old).
All 368 agree now: the program's own function is found before that of the library, as in C++.
New: a class template inside another class or class template (method hoistNested takes it out before the parse);
switch (char c = f()); Rev<L>::type{}; constraints on the parameters of a lambda; f.operator()<7>(); std::predicate;
std::find and its kin over iterators of the program's own; std::type_index as a key and by its name; a std::any or
another class made for a const reference; defaults of a function in a namespace; a std::future given back by a function.
Mended, wrong before:
- a function of the program in a namespace named max, move, string, format, sqrt .. called the library's
- a member function named string() gave an empty std::string
- algorithms over iterators that give a reference to a member of their own saw the last value every time
- a member function whose type is an alias of a reference (using reference = const T&) ended the object it gave
- using type = typename A<T>::type; inside a template that has a type of its own by that name was refused
- hash_code() of a type was a number of our own; the name() of a class declared in main() lacked its place
Refused by name, measured and next: coroutines, calendar dates, std::valarray, wide strings,
std::is_constant_evaluated, threads that wait for each other in turn.

## v42.14 coroutines, and threads that wait for each other (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.14: Claude (Opus 5.6). Written by: Claude (Opus 5.6).
New sample of 48 lines (12 coroutines, 10 waiting threads, 26 mixed), as v42.13 measured it:
6 agree, 34 refused, 8 WRONG. All 48 agree now.
How it works (class CppFiber): each coroutine, and each thread of a program in which one thread can wait for another, runs
in an ooRexx activity of its own. Only one runs at a time: whoever goes on gets the baton (.EventSemaphore), and the engine's
state (method FIBERSTATE) is put away and brought back at each change. All methods of CppEngine are unguarded for this.
- coroutines: co_await, co_yield, co_return; promise_type with return_value, yield_value, await_transform,
  unhandled_exception; operator co_await; symmetric transfer; std::coroutine_handle, suspend_always, suspend_never,
  noop_coroutine; destroy() ends the objects of the frame in the order of C++.
- threads: condition_variable both ways, latch, barrier, counting_semaphore, binary_semaphore, shared_mutex, shared_lock,
  timed_mutex, recursive_mutex, atomic_flag, atomic wait and notify, spinning on an atomic, yield, sleep_for (the clock
  decides who wakes first), detach, std::async as a thread, wait_for of a future, std::lock_guard over a class of the program.
- when nobody can go on, the program is refused: "the program waits for ever". No sample program hangs.
- refused as UB: resume at the final suspend point, destroy twice, a handle that holds nothing or is gone, a local of a
  destroyed coroutine, unlock by another thread, more arrivals than a latch or a barrier was made for.
Mended on the way, wrong before:
- f = g of two std::function shared what was captured instead of copying it, and what f had held did not end
- the elements of a vector of std::function did not end: shared_ptr::use_count() stayed too high
- a program that slept in several threads printed in the order of join, not of time
- a std::thread that is still joinable at its end was let go in silence; now refused: std::terminate
Mended, refused before: a base class named with its namespace (struct P : d::B); static inline members without a value;
Outer<int>::Part as a type; a static function called through an alias of an instance; classes of one name inside two functions;
a lambda for template<class F = Default>.
Still refused by name: std::stop_token with jthread, a timed wait that ends after its time, a detached thread that outlives
main(), from_address, coroutine_traits, std::atomic_ref, std::atomic<std::shared_ptr>, calendar dates, std::valarray,
wide strings, std::is_constant_evaluated.

## v42.15 the calendar, valarray, wide strings, stop tokens (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.15: Claude (Opus 5.6). Written by: Claude (Opus 5.6).
102 lines, as v42.14 measured them: 10 agree, 78 refused, 14 WRONG. 95 agree now, 7 refused, 0 wrong. (About half were
written to narrow down a fault, so the 14 are not a rate.) Four fresh whole programs, as first measured: 3 agree, 1 refused; 4 now.
New, written in C++ and read before the program when it names them (method prelude):
- the calendar of <chrono>: year, month, day, weekday, year_month_day and its kin, sys_days, months, years, hh_mm_ss<seconds>,
  2027y, 4d, January, Monday[1], last, the operator /, << and std::format with %Y %m %d %F %a %A %b %B %j and the rest
- std::valarray with slice, gslice, masks, index arrays and <cmath> over whole arrays
- std::wstring, u16string, u32string, u8string, their views and literals; std::wcout where nothing else writes to stdout
- std::jthread with std::stop_token, condition_variable_any::wait with a token, std::atomic_ref, std::integral_constant as a class
- std::is_constant_evaluated: what the compiler works out is marked before the parse (method constantPlaces); an initialiser
  that the compiler may or may not work out is refused
Mended, wrong before:
- a += b with more than one operator+= in the class took the first one, whatever b was
- a = b of a class with only a template operator= called that instead of the implicit copy
- p->f() through std::shared_ptr<const T> called f() and not f() const
- std::chrono::days{3}.count() printed [3]
- a closure given by value to a function did not copy what it had captured: shared_ptr::use_count() was wrong, and could fall below 0
- the function object of a std::thread did not end with the thread
Mended, refused before: f({object, "a", 2}) for an aggregate; an argument converted by an operator of its class; T(x) by an
operator T; constness through a pointer that is a member; the sizes f(3) in int a[f(3)] and std::array<int, f(3)>.
Still refused by name: a pointer to a wide literal, sizeof of one, std::stoi with std::wstring, raw wide strings,
std::atomic<std::shared_ptr>, coroutine_traits, from_address, time zones, calendar parts of utc_clock and local_days.

## v42.16 every call once, objects as template arguments, more of std::ranges (1 Jan 2027)

Architecture: Tom Dyer. Coding of v42.16: Claude (Opus 5.6). Written by: Claude (Opus 5.6).
Four fresh whole programs, as first measured: 2 agree, 2 refused; 4 now. The second of them led to an old and serious fault.
77 lines, as v42.14 or v42.15 measured them: 23 agree, 30 refused, 24 WRONG. 73 agree now, 4 refused, 0 wrong. (Most of the
lines on calls were written to find out how far that fault went, so the 24 are not a rate.)
Mended, wrong before, in every version up to v42.15:
- f().x += 1, v[i++] += 1, ++f().x, f()[i]: the call or the ++ on the left was done twice or more. What stands on the left
  is now worked out once, after the right side, as C++17 says (methods actsIn, steady, steadyPart)
- a function that gives a reference to a std::pair gave a copy of it; so did v.emplace_back(1, 'a').first = 5
New:
- objects, string literals and floating numbers as template arguments: Field<"id", int>, f<Point{1, 2}>(), k<2.5>()
  (method objectArguments); template <std::integral auto N>; a variable template with a pack of values
- a string literal bound to const char (&t)[N] is the array itself: std::copy_n(t, N, s), std::ranges::copy(t, s)
- std::ranges::partition, stable_partition, the heap, set and permutation algorithms, merge, find_end, adjacent_find,
  mismatch, is_permutation; std::ranges::input_range of a view and of a class of the program
- std::atomic<std::shared_ptr<T>>
Still refused by name: const auto& r = f().x (a part of a temporary kept by a reference), std::copy_n("abc", 4, s),
std::ranges::forward_range of a view, an algorithm of std::ranges named above with a projection.

## v42.17 keys, addresses, braces; fourteen whole programs (2 Jan 2027)

Architecture: Tom Dyer. Coding of v42.17: Claude (Opus 5.6). Written by: Claude (Opus 5.6).
Fourteen fresh whole programs, as first measured: 4 agree, 10 refused, 0 wrong. 11 agree now; 3 are refused by name (a class
template specialised inside another class template; the product of two std::complex whose last digit depends on the time of
evaluation; new in a byte array that is a member of a union). The same three without that one thing agree.
234 lines written around their faults, as v42.16 measured them: 79 agree, 116 refused, 39 WRONG. 209 agree now, 25 refused,
0 wrong. (The lines follow faults that were found, so 39 is not a rate.)
Mended, wrong before, in every version up to v42.16:
- a key of a set or a map was told from another by its printed text: two doubles that differ after the sixth digit, two
  pointers to equal values, and vectors such as {"a b"} and {"a", "b"} were one key (methods keyClass, identity). Keys that
  are double, a pointer, a smart pointer, std::optional, std::variant or a container now work, in unordered containers too
- == and <=> of a std::variant or a std::optional inside a member, a vector, a pair or a map gave false for equal values
- s.c_str() == s.data(), &x == &v[i] of characters, w.begin() == v.begin() + 1 of two views: addresses in one string
- the object that placement new made and the memory it is in had different addresses; an object and its first member too
- the difference of two char* into an array of objects counted elements, not bytes; that of two arrays was given, now refused
- std::optional<std::optional<T>> given an empty std::optional<T> was empty itself
- std::is_same of an alias with a const inside it: now refused, as const is not kept in a type
- template <auto V> given a char, an unsigned or a bool constant took it as an int: now refused
New: decltype(member) in a class; Strong<struct Tag>; std::istringstream in{text}; Json::Arr{1, 2}; main(int, char**) without
names; J j = a std::vector<J>; std::vector<int>{v} as a copy; new int[n][3]{}, new T[n]{}; ::new; std::launder; std::to_address;
std::hexfloat, %a, {:a}; std::hash<std::optional<T>>; std::decay<T>::type and its kin; I::size of an alias to F<..>::type;
the items of braces one after the other: S{i++, i}; T* p = malloc(n * sizeof *p).
Refused on purpose: a[i++] += i, where g++ and the standard differ; the order of pointers to separate objects, and a walk over
a container that is ordered by them.

## v42.18 seven whole programs: destructors, text streams, varargs, enumerations (2 Jan 2027)

Architecture: Tom Dyer. Coding of v42.18: Claude (Opus 5.6). Written by: Claude (Opus 5.6).
Seven fresh whole programs, as first measured: 0 agree, 7 refused, 0 wrong. 6 agree now; 1 is refused by name (a class of
its own made from std::streambuf), and agrees without that class.
116 lines written around their faults, as v42.17 measured them: 34 agree, 76 refused, 6 WRONG. 111 agree now, 5 refused,
0 wrong. Three more wrong answers came to light on the way, and are in the list.
Mended, wrong before:
- std::cout << f, where f is a manipulator of the program, wrote the name of f; a pointer to a function now writes 1
- std::adjacent_difference over its own input read what it had just written, and did not use an operation it was given
- an enumeration as an argument: f(E::A) took f(int) or f(double) before f(...), and an unscoped one took f(double) before
  f(int); the parameter of a template was not bound to an enumeration
- x < "b" and x == "b" of a class with an operator for its own type compared texts and made no object of "b"
- std::bitset of more than 130 bits lost its low bits
- sizeof of a class whose bit-fields change their type, or are followed by a smaller member
- std::char_traits<char>::eof() was 0
Mended, refused before, and valid:
- a member of a class type, given to a function inside the destructor of its object, was called an expired cell
- concept K = P<T>::value; requires P<T>::value; A = R | W inside an enum class with an operator| of the program
New: va_list, va_start, va_arg, va_copy, vprintf and its kin; errno of strtol, strtoul and strtod; if (n = f(); !n);
unsigned : 0; seekp, tellp, std::ios::ate of text streams; flags() and setf() by their bits; x.operator[](1), operator->();
template <class T> operator T(); std::vector<int> v = an object with that operator; std::piecewise_construct; projections in
unique, remove, transform, copy_if, replace, equal, lower_bound and its kin, minmax_element; nothing added to a null pointer.
Refused on purpose: errno beside a function that may set it and is not one of the three.

## v42.19 eight whole programs: stream buffers, files, type erasure, member templates (2 Jan 2027)

Architecture: Tom Dyer. Coding of v42.19: Claude (Opus 5.6). Written by: Claude (Opus 5.6).
Eight fresh whole programs, as first measured: 0 agree, 8 refused, 0 wrong. 6 agree now; 2 are refused by name, and agree
without the part that is refused: a std::vector with an allocator of the program's own (p4), and a class template over
std::views::all_t (p8).
138 lines written around their faults and, 20 of them, around the new parts, as v42.18 measured them: 16 agree, 114 refused,
8 WRONG. 134 agree now, 4 refused, 0 wrong.
Mended, wrong before:
- std::void_t and requires: decltype(T::name) was taken to be there for every T, so a detector said yes for int; a member
  function that is declared and not defined was taken not to be there
- a static variable in a function template, or in a member of a class template, was one for all lambdas it was called with;
  each lambda expression is a type of its own, and has its own
- a.rdbuf() == b.rdbuf() of two names of one stream was false
Mended, refused before, and valid:
- class templates inside of class templates with specialisations, now made with each instance
- &s[i] of a std::string, walked to the end; a void* to any byte; (std::is_same_v<A<int>::type, B>) in parentheses
- x.f<unsigned short>(), and the same with any name of two words or an alias; explicit arguments of a member template lost
  inside of another call
New: std::streambuf, std::stringbuf, std::filebuf as base classes and as objects, std::ostream(b), std::istream(b),
std::iostream(b), rdbuf(b) of std::cout, std::cerr and std::cin, classes made from std::ostream; std::filesystem beyond paths
(below); std::regex::multiline, std::regex_error with code(), m[1].first and second, std::regex_search of two iterators;
template<class R, class... A> class F<R(A...)>; template<> int C::get<int>(); static variable templates of a class;
std::move(b, e, o), std::prev of the program's iterators, std::make_reverse_iterator of them; std::shared_ptr<T>(s, p);
get_deleter; std::allocator_traits; std::aligned_alloc, std::align; engines of the program's own in <random>;
std::variant<A, B>(std::in_place_type<B>, x); decltype(x.*p); std::ranges::view_interface; insert from pointers.
std::filesystem works on the files that the interpreter keeps itself, and never on those of the machine. /, /tmp and the
working directory are there at the start; what is in them is what the program puts there. directory_iterator gives the names
in order, where the order of a real directory is not specified. Not there: links, permissions, times, space, current_path.
Refused on purpose: a read that stops inside of what it took out of a streambuf that cannot take it back.

## v42.20 the memory of a std::string (2 Jan 2027)

Architecture: Tom Dyer. Coding of v42.20: Claude (Opus 5.6). Written by: Claude (Opus 5.6).
Found by the Bench chat (REQ-00019203): since v42.17 a pointer from c_str() was not stopped any more when its string had
grown or had been given a longer text. My own error of v42.17, which gave c_str(), data() and &s[i] one place and lost the
check on the way. Now the memory of a string is an object of its own, CppStore: pointers, references to characters, iterators
and views hold on to it. A text that fits stays in it; one that does not leaves it, and so does reserve() and shrink_to_fit();
a move and a swap hand it on, as libstdc++ does for a text of more than 15 characters. What holds on to memory that the
string has left, or whose string has ended, is refused. So are, for the first time, a pointer into the text of a temporary
(f().c_str() kept), into a string of an inner block, and an iterator of a string that has grown.
Mended too: a pointer into a string followed the name and not the text through std::swap; a pointer into a string that grew
inside of its memory could not reach the new characters.
The room of a string is counted from the first pointer into it, and from reserve(). A string that had grown before may have
more room than that: then a pointer is refused a little early, never late.
tests/programs_v42 has thirteen faulty programs that must be refused, and a good one.
