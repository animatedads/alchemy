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

- The corpus (164/165, 74/75) and the Bench chat's 220 checks are not
  in the package. bench_check.rex, debug_demo, session_demo,
  pentest_demo, race_demo, ddc and crosscheck print the same as v31.0.
- Tom's ooRexx is 5.3.0 r13196. No CATCH or FINALLY is used. The
  runs here were on 5.3.0 built from the GitHub mirror.

### Open (tests/open, not run by run_tests.sh)

- WRONG, silent: temporaries are not destroyed. `h(G(2));`, `mk(5);`
  and `G(6);` print no destructor (temp.cpp). No gate pattern has it.
- `G(G&& o)` is not parsed: move1, move2, move3.
- An ooRexx error comes through: binsearch, lambda, opt.
- e24_uninitmember of the witness: the read of a member that was never
  set is refused. The compilers answer it. The refusal is kept.

### Tests in the package

    sh run_tests.sh

runs test_cpp.rex, tests/run_cases.rex (24 small programs, each a
cause from the gate reports), tests/run_kept.rex (33 whole programs)
and tests/crypto_check.rex. tests/localgate.rex needs the gate, the witness, g++ and
clang++.

## v33.0 one rule for each thing (25 Dec 2026)

- Architecture: Tom Dyer.
- Interpreter up to v31.0: Muse. Muse is resting; the lane is held for Muse.
- Candidate on v31.0: Claude (Opus 5.6). v32.0: Claude (Fable 5.2).
- v33.0, its tests and this section: Claude (Opus 5.6).

v32.0 has no wrong answer on the gate. The gate has 14 kinds of program.
v33.0 was made with programs that are not of those kinds, and there
v31.0 and v32.0 are often wrong without saying so. v32.0 gives a wrong
answer, silently, to 29 of the first 94 cases in tests/small.

### Wrong and silent in v31.0 and v32.0, right in v33.0

1. `0.1 * 3 == 0.3` was true and `1.0 / 3 * 3 == 1.0` was false. A
   literal was kept as a decimal number,
   and - and * did not round. Now every double and float is the nearest
   binary number, half to even, after every operation. float is a type
   of its own. -0, inf and overflow are there. double to int that does
   not fit is refused as undefined.
2. `std::string("7") == "07"` was true, and so was `"a " == "a"`:
   Rexx = compares numbers and ignores blanks at the end.
3. A temporary was never destroyed; a move was a copy.
4. Use of an object after delete, or after its end, was answered.
5. A variable outside a class hid the member with the same name.
6. `default:` that does not stand last was always taken.
7. `for (int x : v) x *= 2;` wrote into v.
8. In `Arr<int,3> a; Arr<double,5> b;` a.size() gave 5: N was one
   variable for the program. T* and vector<T> were not bound at all.
9. A write through `char& c = s[0]` was lost.
10. `{1, 2}` for a double gave whole numbers, so x / 2 was cut.
    `[](int x) -> double` gave an int. `std::abs(-7) / 2` gave 3.5.
11. sizeof of a class with a class, a string or a virtual function.
12. `"\x41"` was x41. `s.append(3, 'x')` appended "3".

### One rule each

- How a value becomes an object: place, store, fresh, returned.
- Order and equality: same, order, before.
- Floating point: cppNearest, cppFloat, cppCompare, and cppMaths for
  the functions of cmath, worked out to 60 places.
- What a name means: placeOf. The function, the object, its class, the
  template's arguments, the namespace, the program.
- Arguments of a template: they belong to the call or to the object.
- A braced list into a type: elementFrom.
- A closure keeps its own this, its own names and its own T.
- What lives as long as the program: a global of any type with any
  initialiser, and a static object made once. Both end after main, the
  last one first. v32.0 ignored the braces of a global object.
- f() and f() const: constTwin. Where it is not known whether the
  object is const, the call is refused by name.

New: member templates, default template arguments, folds with every
operator, initializer_list constructors, operator->, std::tie, reverse
iterators, std::less and its kind, the common algorithms, and variables
named left, right, hex or fixed.

### Measured

Judges: g++ 13.3 with the address and undefined sanitizers, and clang++.

| test | v31.0 | v32.0 | v33.0 |
|---|---|---|---|
| tests/small, 94 cases: right | 5 | 6 | 94 |
| the same: wrong and silent | 26 | 29 | 0 |
| 79 whole programs in 6 batches: right | 4 | 8 | 76 |
| the same: wrong and silent | 7 | 5 | 0 |
| 18 programs of the Bench chat (REQ-00015399): right / wrong | not run | 0 / 9 | 17 / 0 |
| 21 programs with undefined behaviour: answered | 13 | 13 | 0 |
| gate mix, 1,200 new programs (seed 33000000): agree / named / see below / no judge | not run | 1115 / 75 / 9 / 1 | 1115 / 75 / 9 / 1 |
| official gate.rex v0.1-dev2, 1,000 new programs, seeds from the clock (337607750 on) | not run | 944 agree, 44 named, 0 wrong (Bench chat's run, other seeds) | 946 agree, 44 named, 0 wrong, 2 refused as overflow, 8 dropped: open |
| tests/patterns, 1,100 new programs (seed 71000): agree / wrong | not run | 2 / 423 | 1100 / 0 |

The programs above were used to make v33.0, so 76 of 79 says little
about the next program. The first run of each batch does, before
anything was mended for it:

| batch | programs | v32.0 right | v33.0 right, first run | v33.0 wrong, first run |
|---|---|---|---|---|
| fresh33 | 21 | 2 | 6 | not counted |
| blind33 | 16 | 3 | 6 | not counted |
| blind33b | 10 | 3 | 4 | 0 |
| blind33c | 12 | 0 | 5 | 2 |
| blind33d | 10 | 0 | 3 | 0 |
| blind33e | 10 | 0 | 3 | 1 |
| the Bench chat's 18, chosen because v32.0 failed them | 18 | 0 | 12 | 1 |

So expect v33.0 to run about one new program of 30 lines in three, to
refuse most of the others by name, and still to be wrong now and then.
The later batches use more of the language than the first ones.

In the gate mix 9 programs are refused as signed overflow and the
judges answer them. 6 of the 9 overflow when their literals are read
through a volatile variable, so that g++ cannot work them out before
its check. The other 3 were read by hand: g++ rewrites
`b - 2147483647 != 0`, and the overflow goes with it.

Time for the 33 whole programs of v32.0: 0.55 s with v32.0, 0.83 s with
v33.0.

### Changed on purpose

- The text of a NaN is refused. Its sign is not given by the standard:
  for 0.0/0.0 g++ prints -nan and clang++ prints nan. The assert
  "floating-point" of Muse expected nan for sqrt(-1.0), where both
  print -nan. It now asks std::isnan.
- long double is refused by name.
- std::cbrt can differ from glibc in the last bit. glibc does not give
  the nearest number there.

### Open (tests/open)

- blind33_lru: std::list::iterator, refused by name.
- blind33e_pipeline: decltype as a template argument, a parse error.
- blind33e_units: `Q<M+N,S+T>` as a type, a parse error.
- bench33_multi_inherit: more than one base class, refused by name.
- e24_uninitmember of the witness is refused, as before.

### Not tested here

- The corpus (164/165, 74/75) and the Bench chat's 220 checks: neither
  is in the package.
- Tom's ooRexx 5.3.0 r13196. The runs were on 5.3.0 from the GitHub
  mirror. No CATCH or FINALLY is used. Boston Crab v0.80's pitfall
  lint finds nothing in CppInterpreter.cls.

### Tests in the package

    sh run_tests.sh

runs test_cpp.rex (60 asserts), 24 gate cases, 97 small cases, 40 and
114 whole programs and tests/crypto_check.rex. tests/patterns holds
programs with choices, in the gate's format, for temporaries, moves,
members, throwing, order and overloads.
