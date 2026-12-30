# Rexxmas C Interpreter v0.45 — missing-library batch and performance
Architecture: Tom Dyer. Independent ooRexx C implementation, ChatGPT,
24 December 2026. Partner to Muse's Rexxmas C++ interpreter.
Executed as ooRexx objects; no compiler required at execution time.

## Run from the extracted package directory, ooRexx 5.3.0 r13938
    rexx c.rex shared/fib.c
    rexx test_c.rex
    rexx io_test.rex
    rexx debug_demo.rex
    rexx allocation_test.rex
    rexx audit_test.rex
    rexx taint_test.rex
    rexx debug.rex shared/loop.c
    rexx witness.rex shared/fib.c

c.rex is the legacy full signed main-return CLI. It prints the return
value and exits 0 on interpreted success, 1 on refusal. Standard output
of interpreted C is captured in engine~output. witness.rex exposes both.

## Independent comparison protocol
    rexx witness.rex source.c [stdin.bin]
Paths are whitespace-free. Source and optional input file are read as
bytes. The witness CLI supplies no arguments. The engine supports int main() or
int main(int, char **); use the v0.11 recipe to supply guest argv separately. Exactly one TSV line is returned:
  RETURN<TAB>full signed main return<TAB>stdout hex
  REFUSE<TAB>category<TAB>source line (0 unknown)<TAB>stdout hex<TAB>message hex
  ERROR<TAB>harness error
OS status 0 / 1 / 2 respectively. Hex fields preserve NULs, tabs and
newlines, unlike plain line output. The legacy human CLI is unchanged.
Code: .CEngine~new~run(source); set engine~input before execution.

Shared sources in shared/; manifest.tsv: filename<TAB>RETURN|REFUSE<TAB>
full signed return or exact diagnostic category. Defined witnesses run
under native C17, via a wrapper that prints the entire main result.
Do not execute UB witnesses natively without an appropriate contained
sanitizer harness. Compare exact diagnostic reasons; NOT all refusals
are language UB. Native or standards evidence arbitrates disagreements.
Raw Muse v0.6 comparison is observational, including unsupported subset
syntax. Copy compare_muse.rex into Muse's extracted sibling folder.

## Language coverage
- C17-oriented Linux x86-64 LP64 integer profile: char signed, 8-bit
  char, 16-bit short, 32-bit int, 64-bit long and long long, 64-bit
  pointer layout. Unsigned modular arithmetic, integer promotions,
  usual arithmetic conversions for binary arithmetic/comparison,
  two's complement narrowing and arithmetic signed right shift.
  Signed overflow and invalid shifts refused. Hex/octal/decimal
  literals, integer suffixes, simple byte character literals.
- int/void/pointers, typed pointers including multiple indirection,
  local arrays, nested arrays with checked row bounds, array decay,
  scalar and array one-past formation, checked indexing, same-array
  pointer subtraction and comparison, pointer equality.
- Structs with nested fields, struct arrays, self-referential pointers,
  value copy/pass/return, dot and arrow, declared array members; LP64
  simple struct layout. Heap scalar members, member arrays and nested
  row arrays have bounded subobject pointers, including cast and copy.
- Function pointers: named C declarators, typedefs, callback parameters,
  function-pointer fields, arrays through typedefs or raw declarators, array parameters, indirect calls,
  pointer equality, casts between function signatures, returned pointers.
  Stored function addresses are symbolic (not host executable addresses).
- File-scope globals and file-static names in one translation unit,
  persistent function-local static cells, default zero initialization;
  local scopes, recursion, prototypes, basic typedef and enums.
- if/else, while/do/for, switch fall-through, break/continue/return,
  grouped declarations, comma expressions, assignments, compound
  assignments, ++/--, ternary, short circuit,
  bitwise operators and shifts; integer casts; sizeof named type or unevaluated expression (including
  array types, rows, calls, and dereferences). Conditional result typing
  considers both arms without evaluating the unused one. Integer scalar
  const declarations supported; modification refuses TYPE_CONST.
- Object-like and simple function-like macros, undef, nested
  #ifdef/#ifndef/#else/#endif and limited #if (numeric or defined);
  virtual includes; standard header
  names stdio.h/string.h/stdlib.h map to modeled library subset.
- Byte strings, character arrays, simple printf (%d/%i/%u/%x with l/ll,
  %s/%c/%%), puts, getchar, putchar, strlen, strcmp.
- Typed byte-region malloc/calloc/realloc/free; checked memcpy/memmove,
  memset, strcpy/strcat. Heap supports integer, pointer and simple
  struct access, alignment and effective-type checks, allocation bounds
  and void* transport. Virtual pointer representation fragments travel
  with copied bytes; invalid nonzero pointer representations refuse
  rather than manufacture host addresses.
- Little-endian byte views of declared scalars, structs and nested arrays
  including padding, pointer representations, typed memcpy, memset and
  character aliases. Representation copies propagate indeterminate bytes
  without evaluating scalar values; subsequent reads still refuse.
  Canonical byte identities detect memcpy overlap even across member and
  aggregate views.

## Refusals and security
Language: signed overflow, zero division, bad shift count/negative signed
left shift, null, expired pointer, bounds, uninitialized reads, invalid or
double free, misalignment, incompatible effective type, corrupted pointer
representation, null indirect calls (UB_NULL_CALL) and incompatible
indirect signatures (UB_CALL_TYPE), memcpy overlap, writes to read-only strings, invalid format
type/arity, selected direct unsequenced conflicting accesses between
ordinary operands or function arguments. A conflict links the two
journal events. This check detects direct same-frame accesses and does
not claim full C sequencing analysis; it requires audit enabled, default.
The offending accesses may appear in the stopped run's journal, useful
for diagnosing them; interpreter side effects are isolated from host.
Indirect CALL events link their target pointer read, when directly
observable, to the prior write event. Callback address corruption or
invalid signatures cannot cause a native indirect branch.
Typed heap accesses track byte ownership; declared representation byte
reads/writes retain per-byte previous writer IDs, including scalar reads
after byte modification. Aliasing and sequencing are still incomplete.

Security-policy results separate from C UB: unspecified declared padding
observations refused as SEC_INDETERMINATE_PADDING (copying those same
bytes is allowed), gets and simple unbounded scanf refused, unregistered command execution refused; percent-n printf refused
even with valid arguments; live heap leaks reported at normal exit and
optional failOnLeak=1 raises SEC_LEAK; explicit taint sinks refuse
SEC_TAINT before a registered dummy call. Untrusted getchar bytes carry
"stdin"; taint survives integer conversions, ordinary arithmetic,
bit operations, assignment, arrays and byte copies. A tainted format
string is refused. Taint is explicit dataflow, not implicit control
flow, pointer arithmetic taint, or general sanitization proof.
APIs are simulated; no native command/shell/network/syscall execution.

Resource refusals: separate node, recursion-depth, cell allocation,
array/heap byte region, copy and audit-event budgets. Per-region heap
limit currently 10000 bytes; cumulative cell allocation 100000. These
are harness limits, not C undefined behavior or native allocation
failure simulation. Separately, allocator failure injection returns
modeled NULL and allows actual C handlers to execute.

## Memory provenance
By default engine~auditEnabled=1 and each addressed cell access records
[id, step, action, address, function invocation / builtin or dummy,
source line, old value, new value, previous writer or lifetime event].
engine~auditEvents is ordered and reset on each run. IDs are stable
for identical replay. Cells use deterministic scope/region labels,
not identity hashes. Reads link the latest write, region faults link
allocation/free; expired objects, allocations, writes, reads,
security findings and leaks appear in the journal. Source line is
best effort for modeled operations and macro/header origins.
Object API access: e~auditEvents[eventID], e~auditRow(eventID) for one
row without materialising the journal, and e~auditBytes for the
retained size of the journal in bytes (v0.44: journal, chunk index and
dictionary, including an intern-index allowance; see the v0.44
section). e~auditDictLimit bounds the journal dictionary (default
4096 entries; strings beyond the bound are stored inline, rows
identical at any bound). Console audit optionally
filters address fragments, who EVENT inspects a particular event.
Example verified: set#2 line 2 wrote scope1:x from 1 to 7 at event 4;
main#1 line 7 read 7 at event 6, previous writer 4. A free at line 5
is linked by the fault at line 6. Replay restores the same event IDs. Byte mutation and subsequent scalar
read are also checked: the changed byte links its modifying function,
while an unchanged byte links the initial declaration. An indirect call
through a callback assigned by set#2 is traced CALL event 6 -> READ
event 5 -> WRITE event 3, setter source line 3.

## Dummy API and debugger
    e=.CEngine~new
    e~registerHeader("fetch.h","int fetch(int *out);")
    ok=.CDummyResult~new(0,.array~of(.array~of(1,10)))
    e~registerDummy("fetch",1,.array~of(ok,-5,ok))
    d=.CDebugSession~new(source,e)
    d~finish

registerDummy(name,arity,value-or-sequence), repeats last value; FAIL
hard refusal; CDummyResult result plus 1-based argument/value output
writes. Can explicitly taint dummy data with e~taint(value,origin).
e~registerSink("execute",1,"command") checks scalar or NUL-terminated
byte string argument before invocation; a constant is accepted, tainted
argument refused. API call record [name, ordinal, step, arguments,
outcome, writes]. Stable cross-engine fault coordinate is name+ordinal
rather than raw AST tick.

CDebugSession runTo(N), step(), rewind(N), finish() return PAUSE,
RETURN or REFUSE; position is pre-operation boundary, result value or
diagnostic. engine~snapshot and optional tracing expose current scopes,
engine~output, ~calls, ~auditEvents and ~heapLeaks are inspectable.
engine~injectFaultAt(N) refuses before N; zero clears.
Allocator failure configuration:
    e~injectAllocationFailure("malloc",2)
    e~injectAllocationFailure("realloc",1)
    e~clearAllocationFailures

Coordinates are per-name 1-based ordinals. For disabled single fault
pass third argument 0. Injections return NULL without allocating or
freeing existing data; failed realloc leaves original allocation live.
calloc size multiplication overflow is a separate NULL result. Allocation
attempts are exposed via e~allocationCalls (name, ordinal, step, byte
count, attempt/injected-null/size-overflow); a normal attempt may still
be refused by harness resource budgets. Config persists across rewind,
while attempts reset per replay. errno is not modeled.
Console: step s, rewind r, go g N, finish c, state v, calls, audit,
who ID, leaks, simple dummy and fault commands; allocations,
allocfail NAME ORDINAL, allocclear.

Rewind is reproducible rerun from source + configured input/dummies,
not a serialized persistent continuation. Changing outcomes replays
from the beginning. Audit detects some direct unsequenced effects
after collecting operand events. No host-native side effects.

## Evidence on supplied r13938
240 language/security cases (165 defined-result native C17 witnesses,
75 expected refusals including unsupported operations and policy);
7 modeled I/O witnesses, 23 debugger assertions, 36 provenance,
22 allocation fault assertions and 18 taint/policy assertions.
Claude independently tested v0.5: 1,000/1,000 untyped and 298/300
new typed generated programs matched gcc/clang witnesses. Both wrong
results arose from the conditional operator common type. All four
minimized reports now pass v0.6, including hidden long overflow.
The full independently generated typed corpus has not yet been rerun
on v0.6. Raw current outputs in evidence/. Native compiler warns on
the deliberately unevaluated divide-by-zero branch of ternary.c.
Historical console/witness files are v0.3; muse-v0.6.txt is a historical
C v0.5 comparison. Latest cross-engine evidence in the triad test kit.

## Remaining limitations
Floating point, unions, designated initializers, full qualifiers,
full derived declarators, old-style declarations, variadic functions,
wide characters, full preprocessing and multi-unit linkage.
Const integer scalar addresses, pointer/array/member const qualifiers,
const parameters and typedefs not modeled. Conditional static type
inspection covers supported expressions; full constant-expression
constraints, null pointer constant detection and qualifiers incomplete.
VLA sizeof, flexible arrays, aggregate effective type and pointer
provenance incomplete. Declared indeterminate padding observations
are a security policy; heap padding may conservatively refuse as
uninitialized. Aggregate first-member identity and conversions,
relational comparison of distinct members, pointer representation
provenance mixing, full sequencing and alias analysis incomplete.
Virtual LP64 little-endian, no native ABI or external API state, partial errno,
pointer/integer and function/object pointer conversions. No durable
serialized continuation; rewind is replay. Not full C conformance or
proof of security.


## v0.7 Bench product boundary (24 December 2026)

C source runs directly on ooRexx. This release contains no compiler, compiler
invocations, generated machine code, host-execution helper or native test
harness. Earlier native witness references in this README refer only to the
separate development qualification estate, not a product dependency.
The source-only suite passed on the supplied r13938 interpreter:
240 language/security cases, 7 I/O, 23 debugger, 22 allocation, 36 audit,
18 taint plus 49 new Bench assertions (395 in total). No compilation was
used in this qualification.

### Interactive session contract

    e=.CEngine~new
    e~tracing=1
    e~variableTracing=1
    d=.CDebugSession~new(source,e)
    d~finish
    original=d~capture
    d~rewind(statementStep)
    vars=d~variables
    id=d~edit(exactLabel,"27")
    d~step
    d~finish
    modified=d~capture

variables returns detached rows:
[exactLabel, name/path, frameInvocation, depth, type, display, lastWriterId,
editable]. Identity is the exact label, not the display name. Array elements
and struct member scalars are included. Active callers and shadowed variables
remain distinct. Globals occur once. Static aliases use their existing exact
storage identity. Pointers display symbolic C provenance.

edit requires PAUSE at a pre-statement step; it validates the selected cell,
then schedules a deterministic intervention and reconstructs the paused
boundary, so the new value is visible immediately. Integer edits must fit
the declared target type exactly. Pointer edits support NULL/0 only; arbitrary
nonzero pointer addresses are not manufactured. Const, read-only, aggregates
as a whole, uneditable/expired/nonexistent targets, and expression/call
boundaries refuse. Scalar members of aggregates can be edited. This is not
arbitrary code evaluation. The input is a decimal integer value (ooRexx
whole-number representation) or NULL; no expression parser is invoked.

Writes use the existing checked CCell assignment and normal audit journal
with writer owner suffix /debugger:edit#ID. editEvents rows:
[id,step,label,before,after,writeEventId,previousWriterId].
Subsequent reads link to the ordinary WRITE event. The plan captures boundary
kind, depth, source line, exact label, type, prior display and prior writer.
If an earlier intervention changes the later target/boundary, the later
edit is refused as DEBUG_EDIT_STALE, not silently retargeted.

Rewinding before the edit removes it from the reconstructed state. Replaying
through the boundary reapplies it. removeEdit(id) and clearEdits reconstruct
the current boundary without the removed plan; a subsequent finish restores
the original result if the plan was empty. The operator plan is separate from
the C program's memory. Calls are deterministic replay from source, not a
saved execution stack; no external side effects are permitted by the engine.

capture returns a detached directory with source, status, result, position,
output, variables, editPlan, audit, edits, trace, variableTrace, allocations,
liveAllocations. Keep original and modified records as separate objects.
variableTracing is optional (default off); variableTrace rows:
[step,depth,kind,line,variables]. Captured after applied intervention but
before executing each step. variableTraceLimit defaults to 100000 aggregate
rows/boundaries; exceeding it is LIMIT_TRACE, not silently truncated.
The old trace and audit formats are unchanged.

### Automated source-only allocation fault exploration

    z=d~exploreAllocations(100)

Returns [baseline, scenarios, reachedCoordinates, visitedCoordinates].
baseline=[status,result,steps,liveAllocations].
scenario=[name,ordinal,baselineStep,status,result,steps,liveAllocations,hit].
Enumerates each successful allocation attempt reached on the configured
baseline, injects a single NULL at the exact API name/ordinal, executes
the alternate source path, records actual status and result, and restores
the original failure policy and baseline run. cap is 1..1000, default 100;
the count makes incomplete exploration explicit. It does not enumerate
multiple simultaneous failures or dynamically discover all paths.
Live allocations on a refused run are evidence of state at the stop, not
automatically a completed-program leak. No native executable or compiler
is invoked. It does not yet explore every registered dummy API automatically.

### Known limitations

No full alternate execution-stack continuation, pointer reassignment other
than NULL, arbitrary heap cell editing, arbitrary expression watch evaluation,
concurrent execution, complete C language or source-to-machine correspondence.
The debugger records typed intervention and provenance; it is not a sandbox
for unrestricted native calls. Bench's UI and MI placement are separate work.

## v0.8 — branching fault exploration and machine API

The v0.7 single-allocation explorer remains compatible. The new explorer
varies named dummy API results and output-pointer writes, discovers calls
reachable only in error handlers, and preserves the baseline and each
alternative as independent captures. There is no compiler or external
customer program execution.

    alternatives=.array~of( -
      .array~of("fetch","error",-5,.array~new), -
      .array~of("recover","timeout",-7,.array~new))
    z=d~exploreFaults(alternatives,32,2,1,250000)

Catalog row: [dummyName, uniqueVariantLabel, integerResultOrFAIL, writes],
where writes contains [oneBasedArgIndex, scalarInteger] rows. FAIL is a
hard refusal and cannot write outputs. Numeric results and writes use
checked C storage assignment and type conversion. Allocation variants
return NULL. Existing registered defaults and allocation policy remain
in effect.

exploreFaults(catalog, cap=32, maxDepth=2, includeAlloc=1, rowBudget=250000)
returns a directory: baseline (capture), scenarios (array), attempted,
limit (empty if the bounded search completed), rows (capture weight).
Each scenario is a directory: id, parent (0 = baseline), depth, added,
allReached, capture. It explores breadth first up to depth 1..3 and cap
1..100; duplicates of the same unordered exact plan are suppressed.
Dynamic calls from reached branches are candidates. It stops explicitly
on scenario-cap, row-budget, row-budget-baseline or candidate-cap.
Candidate cap is 1000 per parent; rowBudget counts retained journal and
snapshot rows, not bytes, and the baseline capture is returned even if
it exceeds this budget. This is not exhaustive path coverage.
Incomplete/missed guards are retained with allReached=0 and not expanded.
The original configured fault plan is restored and the session rerun to
completion. Manually scheduled variable edits remain active.

Fault plan rows (9 columns):
[kind,name,ordinal,sourceLine,callerInvocation,variantLabel,
 integerResultOrFAIL,writes,parserTokenSite].
kind is dummy or allocation. Allocation rows have result 0, empty writes.
Parser token site is a deterministic index into the expanded token stream,
not a character offset. Ordinal, source line, caller and token site all must
match. A plan is specific to the session's source/headers configuration.
Multiple calls on a single source line have distinct token sites.
Configuration forbids duplicate kind/name/ordinal entries.
Capture has detached faultPlan and faultHits; a hit row is
[kind,name,ordinal,step,line,caller,label,auditEventId,tokenSite].
The ordinary journal records INJECT; API output-pointer writes retain
the dummy writer identity. A guard miss is not an injected failure and
is inferred from an unhit coordinate in the saved plan.

Existing calls rows retain first six fields and append
[line,caller,variantLabel,tokenSite]. Allocation calls retain first five
fields and append [line,caller,tokenSite]. Captures include apiCalls,
faultPlan and faultHits. Original source/trace/variable/audit fields
remain compatible. To replay a captured timeline:

    e~setFaultPlan(z["scenarios"][1]["capture"]["faultPlan"])
    d~rewind(1)
    d~step
    d~finish

See BENCH_API.md for the complete API, MCP config and examples.
CBenchAPI is an in-process ooRexx class. bench_api.rex provides JSON-lines
and a stdio MCP server exposing 13 explicit tools. Both use the same
session and semantics. One session per isolated process; no direct host
permission, network listener, compiler or arbitrary ooRexx dispatch.
Cornerman MI placement is a separate integration responsibility.

Source-only gate: 456 passing checks on ooRexx 5.3.0 r13938: 395 prior,
29 new branching/provenance/refusal checks and 32 JSON/MCP transport
checks. Python 3 is only the test client, not a runtime dependency of
the interpreter or transport. See evidence/v08-source-gate.txt.

## v0.9 — stateless MI recording and cold evidence

Architecture: Tom Dyer. C implementation: ChatGPT. Compact reversible
delta idea follows the KL10 journal and Claude's Objective-C recording.
The original KL10 JournalPointedState.cls in tests/lib is byte-identical
to the user archive kl10_ipl_oorexx_v0.31-dev6-memoryprofile1, SHA256
c67b1f6e251d06d8a838a0acd0d1a6d3fa2619426526bc81ca371f688b6df217.
It is an independent test witness, NOT an interpreter dependency.
CInterpreter.cls is one self-contained source file. Existing C-specific
MCP test adapter remains unchanged; customer tools belong to Cornerman.

    e=.CEngine~new
    e~journalTracing=1
    e~tracing=0
    e~variableTracing=0
    d=.CDebugSession~new(source,e)
    d~finish
    c=d~capture

Capture is now recursively plain directory/array/string/nil. No interpreter
object is needed to serialize it. Existing fields and step numbering remain.
New recording is nil when journalTracing is not enabled. It is a directory
with schema C_RECORDING/1, engine 0.9, count, weight, steps. Each step is
recorded BEFORE the operation, after scheduled variable interventions:

[step,depth,kind,line,auditCount,outputLength,apiCount,allocationCount,
 faultHitCount,editCount,deltaText]

The counts are exact prefixes of the final capture's audit, output bytes,
API calls, allocation calls, fault hits and edit events. The terminal capture
status/result/variables/audit tail are separate from the last pre-operation
boundary. A refused run can have an unrecorded final boundary if the journal
budget was exceeded. Recording a boundary does not execute extra C steps.
The journal limit counts boundary rows plus changed keys, not full snapshots,
and is configurable (journalLimit default 250000); refusal LIMIT_JOURNAL
is explicit. Other executor limits remain.

DeltaText has zero or more groups of five byte strings:
[key,oldExists,oldValue,newExists,newValue]. Each string is decimal byte
length, colon, that many raw bytes; no separators between fields. Existence
flags 0/1 distinguish missing from empty. Each key occurs at most once within
a boundary. Apply new values in order or reverse using old values. Values
are packed using the same length-prefix protocol.

Key meanings:
- @order: ordered list of V keys (retains existing variable order).
- V:<hex exact label>: existing eight-column typed variable row.
- H:heapN: [label,live/expired,byteSize,lifetimeWriteEventId].
- B:heapN[offset]: [address,byteDisplay,lastWriterId].

Heap bytes not written are not fabricated; use the allocation extent and
absence of a byte entry to identify uninitialized storage. Expired regions
and their recorded bytes remain inspectable as forensic data. The heap
view is a byte/lifetime observation, not a dump of executable pointer-tag
metadata. Audit records retain the program/dummy/debugger writer.

An optional reader can be used without running C:

    r=.CRecordedJournal~fromPlain(c["recording"])
    v=r~atStep(100)
    h=r~heapPage(100,1,50)

Variable view and heap page return plain data; the reader may instead be
implemented entirely within Bench using the contract. Both directions work
from delta text, not the ooRexx call stack. Changing program state and
continuing still requires deterministic source replay. Captures can be kept
by Bench while the MI process is discarded.

Fault coordinates are independently available from engine~faultCoordinates
or c["faultCoordinates"], rows [kind,name,ordinal,step,line,caller,tokenSite].
They do not require exploreFaults. Apply one explicit fault plan using
engine~setFaultPlan and launch a separate run. This lets Bench schedule
individual scenarios on independent µMIs. Candidate allocation entries
are successful attempts; dummy entries include each reached call.

### Cold evidence helper (optional)

    text=.CRecordingEnvelope~freeze(c)
    reopened=.CRecordingEnvelope~load(text)

A canonical ASCII C_CAPTURE/1 envelope contains typed scalars encoded as
hex, maps with sorted keys, and arrays. Last line is SHA256 over every
preceding byte. Digest is pure ooRexx SHA-256 (known vector qualified);
no files, host commands, native crypto or compiler required. The helper
rejects changed/truncated text, schema mismatch, missing fields, invalid
journal coordinates, and count mismatches. It is a digest, not an
authentication signature. Cap 2 MiB body in this portable helper; larger
plain records can be stored by Bench using its own streaming freeze
provider. No source execution occurs on load. This is a recorded evidence
freeze, not an executable stack image.

Source-only qualification: 479 PASS rows (456 prior, 22 recording/freeze
checks, 1 timing state comparison). ooRexx 5.3 r13938. Separate benchmark
runs: 14415 boundaries, 440511 delta bytes, one-step rewind 0.000210s
and 0.003306s; half rewind 0.151561s and 0.215758s; replay 6.182675s
and 7.626935s. Times are measurements on this environment, not guarantees.

## v0.10 — portable source replay recipe

The existing C_DEBUG session and recorded journal remain available. New
`.CWorkerRecipe~create(source)` supplies a C_RUN/1 directory with engine
"0.10", and `.CWorkerRecipe~run(recipe)` creates a fresh CEngine and returns
a detached capture. It needs only CInterpreter.cls, no JSON, compiler,
native library, external API service, or existing debugger object. Bench
owns the shared API/transport and scenario scheduling; this is a C worker
object contract, not a second customer-facing MCP endpoint.

All 15 keys are required; create supplies defaults. The fields are:

| Field | Meaning |
|---|---|
| schema, engine | C_RUN/1, exact executable version 0.10 |
| source, input | byte strings, each <= 262144 bytes |
| headers | ordered rows [virtual name, source]; 64 / total 262144 bytes |
| dummies | ordered rows [name, arity, outcomes]; each outcome [integer or FAIL, writes]; writes [1-based pointer argument, integer] |
| sinks | rows [function, 1-based argument, security classification] |
| faultPlan | exact v0.8+ nine-field fault rows (including token site); 100 max |
| editPlan | exact ten-field rows returned by engine~editPlan, guarded by prior target state / writer and statement boundary; 100 max |
| stopAt | 0 = run to completion; otherwise pause before this numbered step |
| stepLimit, cellLimit, auditLimit, journalLimit | explicit positive caps (at most 4000000, 100000, 2000000, 250000 respectively; v0.43) |
| failOnLeak | 0 = report, 1 = refuse on live allocation at exit |

Dummy registrations max 64, outcomes max 100 per dummy / 1000 in total,
writes max 64 per outcome / 4000 total. Duplicate header/dummy names,
unknown fields, sparse arrays, invalid edits and out-of-budget settings
are refused at the recipe boundary. Source failures, e.g. malformed C,
UB and runtime limits, produce captures with status REFUSE. Evidence
includes the exact canonical recipe, pendingFaults and pendingEdits counts
(not hit/applied in this run). A missed guarded fault is not success.
Changing the stop point or plan requires an independent fresh run; the
parent capture is unchanged. The engine verifies edit guards at execution.

Example (ooRexx):

    r=.CWorkerRecipe~create("int main(){return 7;}")
    c=.CWorkerRecipe~run(r)
    f=.CRecordingEnvelope~freeze(c)
    loaded=.CRecordingEnvelope~load(f)
    again=.CWorkerRecipe~run(loaded["recipe"])
    say .CRecordingEnvelope~freeze(again)==f  -- 1

v0.9 recorded evidence remains readable, but v0.9 executable recipes are
not accepted as v0.10: deterministic re-execution requires the matching
engine release. Replay is from source, not a restored interpreter stack.
The journal supports instant inspection without rerunning. Cold freeze
retains the v0.9 2 MiB envelope cap and SHA-256 integrity (not a signature).
Unmodeled guest capabilities, including host file/network I/O, remain
unsupported rather than calling the real host. Recipe validation is not
an OS security boundary: execute in the estate's isolated MI with host
resource limits.

## v0.11 — startup argument memory

The executable recipe version is now 0.11 (still C_RUN/1). create adds a
required `argv` array, making 16 keys. Supply zero to 128 **guest** byte
strings including argv[0] if desired; nothing is inferred from the host
command line. Total string storage, with NUL terminators, is at most 8192
bytes. Embedded NUL, sparse or multidimensional arrays, non-string
values and excessive size are configuration refusals. No host shell is
involved. Direct engine clients use `engine~setArguments(array)`, and
`engine~arguments` returns a detached copy. Default is an empty vector.

Supported entry signatures: the existing no-parameter main and
`int main(int argc, char **argv)`, also `char *argv[]` and constant array
bounds. General array parameter adjustment handles an omitted first
dimension and constant inner dimensions. Static array bounds, VLA
parameter expressions, environment vectors and implementation-specific
entry signatures are not modeled.

The interpreter models a distinct writable pointer array of argc+1 slots
(initial null at argv[argc]), and writable, NUL-terminated character
arrays, each with its own bounds. They are startup storage, **not malloc
objects**; free is refused. argc is marked argv:count, each supplied
character is marked argv:n (zero-based); synthesized terminators are
untainted. The initial copies have writer startup:argv. These startup
cells are visible to normal journal, variable, and intervention APIs
using stable labels startup:argv[i] and startup:argN[i]. Pointer aliases
work normally; rewriting a byte or pointer changes the recorded state.
Guest parameters themselves are separate local cells; changing argc
does not resize the vector. The startup arrays persist through guest
function returns. Bounds checks, null detection, taint format/sink
refusal and exact replay apply without a separate execution engine.

    r=.CWorkerRecipe~create("int main(int argc,char **argv){return argc;}")
    r["argv"]=.array~of("program","argument")
    result=.CWorkerRecipe~run(r)  -- result["result"] = 2

C_RECORDING/1 v0.9 and v0.10 evidence remains readable; replay requires
the exact executable recipe version. Existing standalone development
API remains unchanged and does not expose argv yet (Bench uses the
worker recipe directly). This models source execution and a bounded
startup memory, not an operating-system loader or native process ABI.

## v0.12 — bounded standard-library input and integer conversion

The executable recipe pins engine 0.12 (C_RUN/1, same input fields as
0.11). It still has no dependency on libc or the host command line.

* `atoi`, `atol`, `atoll`: C-locale decimal conversion with early
  stopping, sign and leading whitespace; no digits returns zero.
  A nonrepresentable result is refused as UB_CONVERSION_RANGE.
* `strtol`, `strtoul`, `strtoll`, `strtoull`: base 0 (decimal,
  octal, hexadecimal autodetection) and 2..36, sign, exact LP64
  boundaries, unsigned negation modulo 2^64 when representable.
  Saturation raises a RANGE audit event and sets ERANGE (34) in the
  modeled `errno.h` cell if included. No digits leaves endptr at the
  original string; overflow still advances endptr over all digits.
  Invalid base is an API_ARGUMENT refusal. Successful conversions do
  not clear errno. This is C17 syntax (not the C23 0b prefix).
  The source must be a readable NUL-terminated string. Taint of the
  complete source string is conservatively retained in the result
  including an unconsumed suffix; no implicit-control/pointer taint.
* `fgets`, `fgetc`, `getc`, `getchar`, `feof`, `ferror`,
  `clearerr`: one simulated byte stream, shared position, no host
  file access. Virtual stdio.h defines FILE as void, an opaque model
  of stdin, EOF=-1 and NULL=0. Only the virtual stdin identity is
  accepted; no FILE layout, stdout/stderr handles or file opens.
  fgets includes a consumed newline, writes a terminator and returns
  the destination; EOF before any read leaves destination untouched
  and returns NULL. Size 1 writes NUL with no consumption (explicit
  implementation choice), nonpositive size is refused. Actual writes
  are checked against destination extent (maximum 10001-byte request).
  Bytes consumed from input are tainted stdin, including embedded NUL;
  the synthesized terminator is untainted. EOF records an attempted
  read past the end, not merely arriving at the last byte. No simulated
  I/O error flag yet: ferror returns zero.
* Captures add plain `stream` directory: offset (bytes consumed),
  length, eof, writer (last audit event ID). Each INPUT event
  links the preceding cursor/status writer and names the builtin.
  Rewind via recorded audit count; no input is reread from host.
  Guest destination writes use the ordinary memory provenance ledger.
  The existing source-only worker and 13-tool standalone development
  API remain; no additional customer MCP is introduced.

Older C_RECORDING/1 v0.9/0.10/0.11 records remain inspectable.
Executable recipes require the same version. No independent native
compiler oracle was used for this increment. Formatted input (scanf)
remains unsupported and unbounded conversions are refused by policy.

## v0.13 — virtual files and reproducible I/O faults

C_RUN/1 engine 0.13 adds required `files` (17 recipe fields).
create supplies an empty array; populate it with [path, raw bytes] rows.
Direct clients use engine~setFiles(rows). Paths are literal case-sensitive
guest keys, not normalized paths, and never touch the host filesystem.
Up to 64 files, 64 KiB each, 256 KiB total, 128 handle allocations per
run and 10000 bytes per transfer. File-write journal data is bounded
to 2 MiB independently of the existing capture envelope cap.

New functions: fopen (r/w/a, optional b and +), fread, fwrite, fclose,
fseek, ftell, rewind, fflush, plus feof/ferror/clearerr for these handles.
Separate open handles share file bytes but retain independent cursors,
EOF and error indicators. Writes are immediate (no buffering); fflush
is a no-op success on a valid virtual file. A closed handle is refused.
fread returns complete elements while writing any partial final element;
fwrite checks actual source bytes and refuses uninitialized disclosure.
Append writes always at end; seeking beyond end and writing fills the
hole with zeros. For a+ the initial position is end (model choice).
Update-stream sequencing restrictions and host FILE layout are not
modeled. fgets/fgetc remain stdin-only; fread/fwrite require a virtual
file handle. No directory operations, network, device files, permissions
other than open mode, or host file access.

Captures add `files` directory:
entries rows [path,bytes,lastFileWriter]; handles rows
[pointerDescription,path,mode,offset,eof,open,error,lastHandleWriter,plus].
FILE_WRITE audit events have path as hex and previous offset/overwritten
bytes/length, new offset/bytes/length, with previous writer ID. A truncate
includes old bytes; replay forward from seeds, or reverse from the prior
bytes/length. FILE_READ links prior file writer; FILE_IO, FILE_SEEK,
FILE_STATUS, FILE_CLOSE record handle changes. Buffer memory uses existing
per-cell audit. All virtual file reads are conservatively marked
file:<hex path>, including bytes previously written by the program;
individual original taint tags are not persisted in the file itself.

Fault coordinates include kind "io" with the existing seven-field coordinate
format. Exact nine-field plan rows use variant "error", result 0, writes []
for fopen/fread/fwrite/fclose, or "short" with positive byte cap below
requested bytes for fread/fwrite. Zero-length transfers are not candidates.
Both injected error and short transfer set EIO (5) and error flag when a
handle exists; short transfers commit only actual bytes and return whole
elements. A failed close still closes the handle. File paths absent in
read mode give ENOENT; incompatible open mode gives EACCES. Explicit
plans can be independently scheduled by Bench using faultCoordinates;
the automatic older dummy/allocation explorer does not enumerate I/O faults.

Older C_RECORDING/1 through 0.12 remains readable; executable recipes are
version pinned. Source-only qualification, no external native witness.

## v0.14 — cold file history, byte provenance and I/O exploration

C_RUN/1 engine 0.14 retains the v0.13 recipe fields. The journal reader
continues to accept older C_RECORDING/1 versions for memory inspection;
the new file reader accepts v0.14 worker captures only.

FILE_WRITE audit before/after fields now have a canonical format:
length=N offset=N bytes=HEX exists=0|1 origins=HEX. Offset is zero-based.
The origins field encodes concatenated decimal length:origin strings
(one per changed byte), hex-encoded to preserve bytes and spaces.
Old data distinguishes absent file from existing empty file. Truncate
has offset zero and old full bytes, new empty bytes; zero-fill on
extension is implicit in the new length. The previous event ID still
links file writers. Input taint tags survive through file writes/readback,
and each file read also adds its conservative file:<hex path> origin.
Overwrites replace the persisted source tags; zero-filled bytes have no
source tag. Journal byte limits remain enforced.

    fv=.CFileRecordedView~fromCapture(c)
    state=fv~atAudit(0)              -- recipe seed files, no handles
    state=fv~atStep(20)              -- pre-step audit boundary
    state=fv~atAudit(c["audit"]~items) -- final capture
    why=fv~whyByte("out",0,c["audit"]~items)

The file view moves forward/back through the detached audit, without
running source or invoking host I/O. state has entries/handles in the
same format as c["files"], plus auditCount. why returns raw byte, writer
audit ID (zero for seed) and origin. Reverse removes a newly created
file, reverses truncation, overwrites and zero-fill, and restores prior
handle states. The reader checks delta lengths, presence and writer
coordinates; it is not an authentication/signature mechanism.
whyByte scans backward for the last affecting write. No measured speed
claim for this file view; the existing memory journal benchmark is separate.

Direct CDebugSession~exploreFaults adds optional sixth argument includeIO=1
(default 0 for compatibility). It enumerates a zero-byte "error" variant
at reached fopen/fread/fwrite/fclose calls, including newly reached
fallback paths; exact guarded coordinates and scenario/row caps apply.
Explicit short-byte caps remain supported via plan rows, but the
automatic explorer does not enumerate short caps. File byte and file
audit payload sizes contribute to exploration weight (64-byte units).
The worker remains source-only and stateless for execution; historical
inspection is source-free, but changed continuation still needs replay.

## v0.15 — Boolean and LP64 integer headers

The source interpreter now models C17 `_Bool` as a distinct one-byte
integer type with values 0 and 1. Scalar conversion uses truth (not
modulo 256), including pointer-to-Boolean conversion. Integer promotions
produce int. Declared and heap representation reads reject byte values
above 1 as UB_BOOL_REPR in this selected ABI model. Copies, arrays,
structs, function arguments/returns, integer taint and the journal use
the same ordinary typed-memory machinery. Pointer-origin taint is still
not modeled; scalar const support remains limited.

Four virtual headers are available without any native system headers:
* stdbool.h: bool, true, false and __bool_true_false_are_defined.
* stdint.h: exact, least and fast 8/16/32/64-bit integer typedefs,
  intptr_t, uintptr_t, intmax_t, uintmax_t and their limits; SIZE_MAX,
  PTRDIFF_MIN/MAX and WCHAR_MIN/MAX. Linux LP64 fast types are 8-bit
  for fast8, long for fast16/32/64. Integer-to-pointer conversions
  remain incomplete; typedef support does not imply native addressing.
* stddef.h: size_t, ptrdiff_t, wchar_t and NULL. No offsetof or max_align_t.
* limits.h: CHAR_BIT, MB_LEN_MAX and signed/unsigned integer extrema.

All headers have include guards. The implementation does not yet offer
INTn_C / UINTn_C macros (token pasting is absent), wide-character
operations, or all optional header definitions. C_RUN/1 engine 0.15
requires matching executable recipes. C_RECORDING/1 readers retain
earlier compatibility and the file view accepts both 0.14 and 0.15.
No compiler is involved in the product or the acceptance suite.

## v0.16 — optional language flavours and preprocessor qualification

Architecture: Tom Dyer. Implementation: ChatGPT. The default object engine
still runs source directly on ooRexx and is self-contained. C dialect and
target ABI are separate. ISO profiles are selectable by a CDialect object:

    e=.CEngine~new
    e~dialect=.CDialect~new("c90")
    result=e~run(source)

Supported selectors: c90, c95, c99, c11, c17 (default), c23. These are
**subset profiles, not complete standards implementations**. They set
__STDC__/__STDC_VERSION__ as compatibility signals. C90/C95 refuse //
comments, long long types/literals, _Bool, stdbool.h/stdint.h, for
declarations and mixed declarations/statements. C23 adds bool, true,
false and binary literals; older modes refuse binary literals. C99/C11/C17
have the existing feature subset and different version macros, not full
language-difference enforcement. C90 VLA constraints, old-style definitions,
complete C23 syntax and the other existing language gaps remain.

Preprocessor: real compound defined expressions, comparisons, integer
arithmetic/bit operations, undefined identifiers as zero, short-circuit
conditionals, #elif first-match semantics, typed conditional arms and
protected predefined macro names. Remaining limitations include full macro
rescan/token pasting, variadic macros, #line, precise source origin and
conformance for all preprocessing integer expressions.

### Optional IBM ILE C flavour

The module src/CDialectIle.cls subclasses CDialect; the core has no ILE
imports or IBM-specific test branches. Load it only when wanted:

    ::requires "CDialectIle.cls"

    opt=.directory~new
    opt["LANGLVL"]="ANSI"
    opt["TGTVRM"]="540"
    e=.CEngine~new
    e~dialect=.CDialectIle~new(opt)
    result=e~run(source)

Supported option keys are LANGLVL (ANSI/EXTENDED), DFTCHAR
(SIGNED/UNSIGNED), TGTVRM and IBMC (three decimal digits), SYSIFCOPT
(IFSIO/IFS64IO/NOIFSIO), TERASPACE (YES/NO). A leading asterisk is
accepted. Defaults EXTENDED, UNSIGNED, 750, 750, IFS64IO, NO.
This initial **macro compatibility** flavour uses the IBM ILE compiler
identity, revision/target, character, IFS and teraspace selection macros,
and C95 ANSI / C99 extended subset grammar; it does not advertise every
IBM macro and does not implement pragma-driven option changes. It is not
an IBM i ABI implementation. DFTCHAR, SYSIFCOPT and TERASPACE currently
select preprocessing branches only; runtime char remains signed, file
I/O remains virtual, size_t remains 64 bits, and pointers remain 8 bytes.
The runtime ABI is explicitly linux-lp64. Do not use it to validate IBM
object layout or pointer semantics. IBM i 7.5 ILE C/C++ Programmer's Guide
SC09-2712, pp. 396-401 distinguishes 16-byte pointer libraries, teraspace,
and C++-specific 8-byte runtime binding; the true IBM pointer model and
EBCDIC require a separate target feature module. Predefined macro reference:
https://www.ibm.com/docs/en/i/7.5.0?topic=macros-ansiiso-standard-predefined
and IBM ILE C/C++ Compiler Reference SC09-4816, predefined macros chapter.
No IBM API, MI calls, compiler or native atomic execution is introduced.
The cited GCC atomic extensions in the user's material are C++-only;
they are not silently added to the ILE C flavour.

### Worker and Bench contract

C_RUN/1 engine 0.16 adds dialect, standard, abi, dialectOptions (directory)
to the recipe. CWorkerRecipe~create(source,flavour) stores a detached
selection. ISO replay resolves the stored standard automatically.
For a non-ISO flavour the trusted caller must load and supply the module:

    f=.CDialectIle~new
    r=.CWorkerRecipe~create(source,f)
    c=.CWorkerRecipe~run(r,f)

The worker validates name, standard, ABI and exact options; it does not
load executable module code named by untrusted input. An IBM target ABI
request is refused as ABI_UNSUPPORTED. Recipe versions stay pinned;
historical memory and file-record readers still accept their supported
older versions. The standalone development MCP is unchanged, and Bench
owns the common API. Use rexx dialect.rex ile source.c (or ile-ansi,
or any of the ISO selectors) for a direct language-mode example.
Union and bitfield work was postponed in favour of the requested dialect
architecture. Full C and IBM i conformance is not claimed.

## v0.17 — AIX Open XL 17.1.2: selectable Power64 integer subset

Architecture: Tom Dyer. Implementation: Luna (ChatGPT).

`src/CDialectAix.cls` is an optional subclass, not an AIX compiler, binary
emulator or full AIX ABI. Its ABI identifier is deliberately
`aix-power64-integer`. It models the explicitly selected 64-bit,
signed-plain-char, hosted C integer subset. The underlying scalar and simple
aggregate layout remains LP64; **both stack/object and heap byte
representations are now big-endian**, including pointer-token bytes.
Pointer tokens are abstract interpreter identities, not native addresses.
No native AIX executable, compiler, host syscall or host file is required.

    rexx dialect.rex aix64 program.c

API: `engine~dialect=.CDialectAix~new(options)`; explicitly load
`CDialectAix.cls` in the trusted host. Worker recipe/capture records the
flavour, ABI, standard and detached options. Cold replay requires the
same trusted module/options. ISO remains little-endian; ILE remains the
previous macro-only Linux LP64 profile. Older frozen evidence remains
readable; execution recipes require the matching engine version.

Options (interpreter defaults, not IBM compiler defaults):
- STD: c90, c99, c11, c17 (default c17, the existing supported language subset)
- MODE: 64 only (the real compiler also supports 32; refused here)
- CHAR: signed only in v0.17 (historical; v0.20+ defaults to unsigned, CHAR=signed overrides)
- CPU: pwr7, pwr8 (default), pwr9, pwr10
- HOSTED: 1 only
- PTF: three or fewer decimal digits, default 0

Reference: supplied IBM Open XL C/C++ for AIX 17.1.2 User's Guide,
SC28-3312-02 (user.pdf), chapter 8, tables 15–20, printed pp. 103–109;
compiler modes pp. 17–18. Macro model covers selected compiler identity,
platform, architecture, C standard, size type and hosted settings.
No claim of all predefined macros; dynamic file/date/time/function/counter,
function-like version macros, GNU extensions, vector types, floating-point
formats, atomics, native calls, XCOFF, 32-bit layout, bitfields, pack
pragmas, AIX libc and actual Power calling conventions remain unqualified.
The interpreter's protected-predefined-macro policy is stricter than
IBM's for unprotected macros.

The source-only tests compare byte order on identical programs under ISO
and AIX, independent expected 16/32/64-bit encodings, local and heap
writes, pointer copying/provenance, partially initialized bytes, and
frozen recipes. No actual IBM hardware/compiler comparison has been
performed, so this is implementation-level evidence, not production ABI
certification.

Bench JSON and MCP open accept dialect="aix-openxl" and dialectOptions;
state reports the selected ABI and byte order, including after replay.

## v0.18 — target plain-char semantics and formatted input

Architecture: Tom Dyer. Implementation: Luna (ChatGPT).

AIX CHAR accepts signed or unsigned. ILE DFTCHAR now affects actual
plain-char execution as well as its macro profile. ISO remains signed.
The internal type uplainchar is distinct from unsigned char, has unsigned
8-bit arithmetic representation, and promotes to int. The parser,
string literals/initializers, heap and stack representations, startup
argv, fgets and strtol char **, and built-in limits.h follow the dialect.
Custom registered limits.h is not silently rewritten. The Bench API
reports plainCharSigned (decimal string 1 or 0) with the existing
profile fields. The ILE platform remains otherwise Linux LP64.
AIX 32-bit mode is still refused: it requires an independent long rank,
width, pointer width, size_t, ptrdiff_t, header and literal model, not
a change to sizeof alone.

scanf and sscanf now support d/i/u/o/x/X (including hh/h/l/ll), c, s,
bounded scansets, field widths, suppression, literal matching, C-locale
whitespace and literal percent. Scanset ranges use ascending byte
order; descending ranges explicitly refused. scanf shares the virtual
stdin cursor and EOF flag; sscanf uses the guest string, never host
input. EOF and matching failures preserve untouched output cells.
Writes go through normal checked lvalues and carry builtin:scanf or
builtin:sscanf writer IDs; stdin taint is propagated (sscanf conservatively
propagates the combined source-string taint). Numeric overflow, wrong
variadic destination type, missing arguments, null/dangling/readonly
destinations, overrun including NUL, and overlapping sscanf source and
destination ranges are refused. Unbounded writing strings/scansets,
%n and input-controlled formats remain explicit security policy refusals.
Format and destination type are checked before any input is consumed;
this is deliberately stricter than libc for unreached conversions.
Field/width budget is 10,000. Partial %c at EOF is an input failure.
Floating, wide, positional, allocation, pointer and other conversions
are not implemented. No native AIX/ILE library or hardware oracle used.

Recorded engine 0.18 recipes retain the selected module and options;
old recordings remain readable, but execution requires matching engine.

An additional deterministic Python client runs 175 generated scan cases
across ten integer types, decimal/octal/hex, both input methods, AIX and
ISO, exact field widths, and representability boundaries. The arithmetic
expectations are independent of the interpreter; no compiler invoked.

## v0.19 — AIX 32-bit integer execution personality

Architecture: Tom Dyer. Implementation: Luna (ChatGPT).

Source: IBM Open XL C/C++ for AIX 17.1.2 Migration Guide, GC28-3309-02,
chapter 4, table 13 and table 14, printed pp. 73–75, and User's Guide,
SC28-3312-02, chapter 8, table 15 (`__SIZE_TYPE__`) and table 18
(`__64BIT__`). AIX MODE accepts 32 or 64, with the existing interpreter
default 64; the actual compiler defaults to 32. Use

    rexx dialect.rex aix32 program.c

or engine~dialect=.CDialectAix~new(options) with options["MODE"]="32".
The API accepts dialect="aix-openxl", dialectOptions={"MODE":"32"}
and reports abi="aix-power32-integer", pointerBytes=4, longBytes=4.
Do not interpret that identifier as a full native ABI. Both AIX profiles
use big-endian representations. ISO/ILE remain unchanged.

The ILP32 subset uses a distinct internal long32/ulong32 type with long
rank (greater than int) and 32 bits, rather than making long an alias of
int. Literals select types using target limits; usual arithmetic
conversions, bitwise operations, shifts, signed range refusals and
unsigned modular arithmetic use those tags. The preprocessor continues
using its independent intmax/uintmax 64-bit arithmetic. Supported
integer constant expressions now share checked typed arithmetic rather
than raw Rexx numeric arithmetic. Enumerators outside the modeled int
range are refused. Existing unsupported constant expressions remain
unsupported.

Pointers are four-byte abstract tokens in ILP32; byte-level provenance,
lifetime, alignment, effective type and bounds checks remain in force.
Sizeof, pointer subtraction, array/vector layout, simple natural-aligned
structures, startup argv, standard integer library return and argument
types, virtual file positions and allocation multiplication limits
follow the selected widths. The modeled ILP32 stddef/stdint/limits
headers provide appropriate integer widths and limits; size_t unsigned
int is documented by IBM. ptrdiff_t int, intptr_t/uintptr_t long and
int_fast16/32 int are model choices, not claims about vendor header
typedef identity; wchar_t and fast-type identities are not natively
qualified. Registered custom headers are preserved. 64-bit and 32-bit
long long natural alignment, aggregate layout, native calling convention,
XCOFF, OS services, actual libc, vectors and floating types are not
fully qualified. Only natural integer structure layout is modeled.

No IBM compiler/native machine used. The acceptance gate includes
manual-derived ILP32 cases and independent generated integer arithmetic
witnesses under both modes, plus all earlier tests. Old recorded evidence
remains readable; executable recipes require matching engine version.

Final generated AIX witness: 336 independent arithmetic/byte checks plus
two API writer-chain and rewind checks (338 total); all passed. The
previous 175 generated scanner cases also passed on v0.19.

## v0.20 — external test coverage, aggregate and formatted output

Architecture: Tom Dyer. Implementation: Luna (ChatGPT).
No customer source is compiled.

Independent source-only witness: [c-testsuite](https://github.com/c-testsuite/c-testsuite)
revision `5c7275656d751de0e68b2d340a95b5681858ed07`.
All 220 single-execution cases with expected output and tags were retrieved
from that pinned revision and run as supplied through `witness.rex` on the
default dialect, with a 20-second wall-clock watchdog per case. Results:
130 exact output/return agreements, 90 explicit refusals, zero wrong
completed executions, zero harness errors, zero timeouts. This is **59.1%
agreement on this corpus**, not full C conformance or proof that every
refusal is appropriate. Of the first 68 cases trialled before modification,
47 previously agreed, 49 now agree, and no previous agreement regressed.
No third-party test source is redistributed: individual case licensing
varies. `evidence/v20-external-suite.json` records paths, tags, SHA-256
of inputs and expected outputs, classifications and diagnostics.

To reproduce with an independently obtained checkout of that revision:
```sh
python3 external_suite.py /path/to/c-testsuite report.json
```
The host Python script is solely a test driver; the C executes in ooRexx.
Other sources located: coreux/libstdc-tests revision
`cadf397b5386f990728db66ec95a7a8a76c7be1b` (Apache-2.0);
nigelargriffiths/AIX-Performance-Tools-Roll-Your-Own revision
`0c56d7c9b70dcfc8ed730b02faa1ac704c321183` (no repository license
identified). Neither has yet been run; the latter needs virtual AIX APIs.

New source behavior:
- Positional struct initializers, explicit nested braces and arrays of
  structs; omitted fields zero-filled. Designated initializers, brace
  elision and unions are not added.
- `sprintf` and `snprintf` share the checked `printf` renderer.
  Integer fixed field width, zero padding, left alignment, octal and
  upper-case hexadecimal are supported. `snprintf` returns the untruncated
  length; zero capacity does not dereference the destination. Destination
  bounds, read-only/const and overlap are checked before writes, which
  use the existing audited cells; output conservatively carries the
  combined provenance taint. `%n` and tainted formats remain refused.
  Precision, dynamic widths, floating output and other flags are not
  claimed; vendor libc behavior is not qualified.
- Empty preprocessing directive accepted.
- Autobuilder log label shortened to avoid the v0.19 filename-length error.

Remaining external refusals: 63 parser, 15 preprocessor, 3 declaration,
2 step budget, 7 other (link, bounds, effective type, lexical, format,
stream, type). Review individual cases rather than treating all as defects:
some are intentionally outside the supported profile or invoke undefined
behavior. Prioritize declarators, anonymous aggregates, preprocessing,
and AIX modeled system APIs.


### AIX default plain char correction (REQ-00015619)

Both AIX MODE 32 and MODE 64 now default to unsigned plain char, following
Tom's instruction and Gemini's XL AIX reference. Explicit CHAR=signed
remains available (Open XL -fsigned-char); ISO defaults are unchanged.
CHAR_MIN=0, CHAR_MAX=255, integer promotion and byte storage use the
existing unsigned plain-char implementation, not a macro-only adjustment.
The Open XL macro set defines __CHAR_UNSIGNED__ and _CHAR_UNSIGNED_ when
unsigned. Classic XL _CHAR_UNSIGNED, _CHAR_SIGNED and __CHAR_SIGNED__
are not injected in the Open XL flavour: supplied IBM Migration Guide
GC28-3309-02 p43 lists these as discontinued and notes the trailing
underscore spelling _CHAR_UNSIGNED_ remains. User Guide SC28-3312-02
chapter 8 documents __CHAR_UNSIGNED__. C++ owner notified on the joint
Rasen Falcon lane; no claim of a native IBM witness.

## v0.21 — source declarations and C99 aggregate designators

Architecture: Tom Dyer. Implementation: Luna (ChatGPT).

- Named, anonymous and nested struct definitions now use one parser path,
  including typedefs, declarations of objects alongside definitions, and
  standalone tag declarations. Block tags have distinct internal identities,
  can shadow outer tags, and restore outer visibility on exit. Incomplete
  types are allowed through pointers, but incomplete object/layout use,
  by-value self-recursion, and incompatible aggregate assignment refuse.
  New tags introduced in parameter lists are explicitly not modeled.
- Single-component C99 array and member designators at each brace level,
  including sparse inferred arrays, mixed positional/designated continuation,
  nested explicit braces and zero-fill. Unknown members, out-of-bounds
  indices and repeated designators refuse before that aggregate's writes.
  Repeated designators are legal in some C cases, but are deliberately
  unsupported here rather than silently selecting an evaluation order.
  Multi-component paths, brace elision, unions and compound literals
  remain unimplemented.
- File-scope compatible tentative non-array declarations share one cell.
  Pure extern declarations do not create storage, and a later definition
  supplies it; unresolved uses refuse. Conflicting type/linkage,
  multiple initialized definitions and repeated array declarations refuse.
  Full translation-unit linkage, extern arrays with unspecified extent,
  local extern declarations and separate compilation remain out of scope.
- Scope, initializer, storage and invalid-access regressions are executable
  directly in ooRexx. No compiler or externally supplied source is embedded.

Both C v0.20 and Claude C++ v37.3 now implement unsigned AIX plain char
by default (REQ-00015619 behavior resolved); C v0.20 Autobuilder PASS
run 20261226T153738Z-c71b4854a05c-f51bd005. C++'s receipt is checked
separately; exact macro-set parity is not claimed.

Independent corpus: same pinned c-testsuite revision as v0.20. All 220
cases run directly through the final interpreter; 156 exact agreements
(70.9%), 64 explicit refusals, zero wrong completed results, harness errors
or timeouts. 26 newly agreeing cases and zero previously agreeing cases
regressed. This is corpus coverage, not a C conformance claim.
Remaining refusals: 39 parser, 15 preprocessor, two execution budget,
two type, and six other (link, bounds, effective type, lexical, format,
stream). See evidence/v21-final-external-suite.json for per-case evidence.
C++ v37.3 Autobuilder PASS run 20261226T154216Z-9bedb3963ccc-13f572b1.


## v0.22 — preprocessor expansion

Architecture: Tom Dyer. Implementation: Luna (ChatGPT).

- C99 variadic macros and __VA_ARGS__, including empty variadic-only calls
  and comma-separated argument sequences. Named GNU variadics, __VA_OPT__
  and GNU comma-swallow extensions remain unsupported. C23 permits an
  omitted trailing variadic argument; earlier profiles require one.
- Stringification uses the original token spellings and whitespace
  boundaries, not evaluated strings or macro-expanded arguments. Token
  pasting uses raw arguments, supports empty placemarkers, validates that
  the result is one supported token, then rescans. Function-like macro
  names produced at a replacement boundary can consume the caller's
  subsequent arguments. Recursive expansion remains an explicit refusal;
  full ISO hide-set semantics are not claimed.
- Backslash-newline splicing and comment replacement happen before
  directive recognition. Directives require a logical beginning of line.
  Comments in inactive groups cannot introduce directives; quoted literals
  are protected. CRLF input is normalized. Physical source lines are kept
  separately from logical __LINE__ (with numeric #line and macro
  expansion), so error/provenance coordinates remain physical.
  #line filename overrides, __FILE__, trigraphs, full preprocessing-token
  grammar and macro-generated include names are not qualified.
- #pragma push_macro/pop_macro is a deterministic extension, limited to
  the registered macro table, including virtual-header nesting. Other
  pragmas are refused, not silently ignored. #error raises a readable
  preprocessor refusal.
- No host compiler, include search or external preprocessing is used.
  Only registered virtual headers are accessible.

Independent pinned c-testsuite: 165/220 exact agreements (75.0%), 55
explicit refusals, zero incorrect completed results, zero regressions
relative to v0.21 (9 newly agreeing). This is measured corpus agreement,
not percentage of all GCC, GNU extensions or Linux APIs. In particular
floating point, stdarg, wchar and native operating system compatibility
remain unqualified. Per-case evidence is in
evidence/v22-release-external-suite.json.

## v0.23 — checked native library delegation

Architecture: Tom Dyer. Implementation: Luna (ChatGPT). Customer C remains
source interpreted; no compiler or JIT is involved. The default engine and
JSON/MCP workers have no native dependency. New modeled calls: abs, labs,
llabs, memcmp, strncmp, strspn, strcspn. The optional host-owned provider
also delegates strlen and strcmp. Nine fixed symbols, scalar or read-only
bounded scratch buffers only. Native provider is optional, requires
estate Foreign Runtime v0.22.6 (foreign.cls and libforeign_runtime.so)
with qualified linux-x86_64-le-lp64 and trusted package metadata.

From this package root, set REXX_PATH to include src and the installed
Foreign Runtime rexx directory, and LD_LIBRARY_PATH to its installed
native library directory, then run:

    rexx foreign_libc_test.rex

Trusted ooRexx host integration:

    e=.CEngine~new
    provider=.CForeignLibc~new  /* trusted package root, default "." */
    e~foreignProvider=provider
    result=e~run('int main(){return abs(-8)+strlen("abc");}')
    provider~close

    ::requires "src/CInterpreter.cls"
    ::requires "src/CForeignLibc.cls"

Native calls are restricted to the ISO Linux LP64 personality. AIX/ILE
are refused for this provider rather than silently invoking Linux libc.
Guest-defined functions win; a registered dummy deliberately overrides
the library for fault scenarios. Nothing in interpreted C selects a
library, metadata, host address or symbol outside the allowlist.
Native library files and metadata are trusted deployment assets. Launch
inside the isolated MI for customer work; this is not a native sandbox.

Each delegated call checks argument count, integer conversion/range,
null/lifetime/bounds, character type and initialization before crossing
the boundary. Bounded memcmp checks the whole input representation;
strncmp copies only bytes observed up to mismatch, NUL or limit. Null
pointers even for zero count are deliberately refused. Indeterminate
padding may be refused by policy. All guest reads retain their writers;
result taint includes the input origins. FOREIGN_CALL and FOREIGN_RETURN
audit rows link exact copied inputs, provider identity, raw native result,
caller, line and step. Audit must be enabled. Comparisons return the
canonical sign to C, not a promise of glibc-specific magnitude.

Direct CDebugSession capture includes these audit rows and journal
boundaries. An offline CForeignReplay constructed from a complete audit
supplies recorded results without loading Foreign Runtime:

    replay=.CForeignReplay~new(capture["audit"])
    e=.CEngine~new; e~foreignProvider=replay

Rewind resets the replay cursor. Exact symbol/order/bytes are checked;
changed calls and exhausted recordings refuse, never guess. Replay
provenance is prefixed recorded:. A branch requiring new inputs must use
the trusted live provider. Cold JSON/MCP worker recipe selection of a
native provider remains intentionally disabled; no arbitrary foreign
symbol, pointer result, writable buffer export, callbacks, OS calls,
locale-dependent or floating-point APIs yet. Replay consumes evidence
from a trusted recording, not an authenticated remote attestation.
Tests: library_bridge_test.rex (source-only gate); foreign_libc_test.rex
(real estate dependency, separate optional gate).

## v0.24 — source language coverage

- Function-wide ordinary labels, forward/backward goto, entry into nested
  compounds, conditional arms, while/do bodies and switch, with explicit
  lifetime expiry on scope exit. Forward transfer past fixed automatic
  declarations allocates indeterminate cells without evaluating skipped
  initializers; skipped declarations have their own journal boundary.
  Refuse VLA-scope entry, skipped static declarations, backward transfer
  across declarations and entry into for-loop bodies. Label-before-
  declaration C23 extensions not yet modeled.
- Switch now uses the same source control-flow routes: case/default may
  appear in nested statements, unbraced switches, including Duff-style
  entry into a do loop. Correct integer promotion and case conversion,
  duplicate converted-case refusal, fall-through and break/continue.
- Grouped file-scope object/function declarations; fixed block prototypes
  checked against a file-scope declaration; local typedefs and enum
  definitions with lexical restoration, enum definitions in member types,
  ordinary/parameter shadowing of enumerators.
- Standard narrow byte escapes including 1–3 octal digits and variable
  hexadecimal digits, escaped control characters and single-byte wide
  character literals. Out-of-range byte escapes refused; wider Unicode
  character/string representations still unmodeled.
- Explicit void casts evaluate their operand and discard the result.
  Default Linux LP64 personality advertises __LP64__ and _LP64.
- Full floating-point arithmetic, unions, complex declarators, general
  variadic functions, qualifiers and GNU statement expressions remain
  outstanding. This release does not change connector architecture.

Independent external suite uses the same pinned 220-case corpus and
does not compile or execute customer C natively. Correct explicit
refusals are not treated as language-coverage passes. Source locations
remain physical provenance; source interpreter and debugger use the
same execution engine.


## v0.25 — shared library connectors

Architecture: Tom Dyer. C adapter: Luna / ChatGPT. Shared OpenSSL
contract/provider: Claude (Fable 5.2). All customer C source is interpreted.

Separate installed package dependencies (not copied into the C package):
oorexx_rexxmas_connector v0.1 (RexxmasConnector.cls),
oorexx_rexxmas_connector_openssl v0.1, oorexx_crypto v0.8.7,
runtime_reference v0.4 and oorexx_foreign_runtime v0.22.6.
The Autobuild integration sets their versioned REXX_PATH and native paths.
For local use set REXX_PATH to this package's src and those packages' src
(or rexx) directories; LD_LIBRARY_PATH includes the installed Foreign Runtime
build and crypto native paths. No connector needed for legacy C-only usage;
the source regression script includes the connector fixture and needs the core.

Host-only registration:
    e=.CEngine~new
    e~dialect=.CDialectAix~new
    lib=.COpenSslLibrary~modelled
    e~addLibrary(lib)
    result=e~run(source)
    events=e~foreignJournal

    ::requires "CInterpreter.cls"
    ::requires "CDialectAix.cls"
    ::requires "COpenSslLibrary.cls"

The C-only OpenSSL wrapper adds SHA256/SHA512/MD5 prototypes using size_t
to the published connector's existing virtual headers. It does not implement
any cryptographic algorithms. Core/crypto and OpenSSL connector classes
remain separate packages. Reference provider ID indicates whether SHA256
uses the estate Foreign Runtime switch; SHA512/MD5 pure ooRexx.
This is a modelled OpenSSL API, not an invocation of libcrypto's OpenSSL API.

Generic CConnectorLibrary(contract, provider) registers approved functions;
override(name, provider) is host-only, per-function. Guest function bodies and
registered dummies still take precedence. Explicit C prototypes required
(virtual header can supply them). Prototype-only const pointees accepted for
input; unsupported qualified guest function definitions remain refused.
Bytes are copied and checked; integer inputs converted using C declaration
then range-checked by contract. Return integers checked against declared
guest width; INT_OUT exact width and signedness; RETURN_ARG original guest
pointer. Input/output aliases conservatively refused, read-only/expired/short
destinations refused before provider. Writes go through normal C audit.
Byte output restricted to declared character objects or untyped/character
heap bytes; aggregate/typed pointer representation writes not supported.
10,000-byte guest buffer budget. No secret, nullable, handle, callback,
stateful or variadic connector contracts. No provider selection from source,
recipes or MCP. Native execution must take place in trusted isolated MI.

Live native full run can be sealed with lib~seal. A new replay library is
.CConnectorLibrary~replay(contract,events); replay creates a fresh ordered
recorded provider each run. Live NATIVE stepping refuses until sealed; no
automatic live fallback. Capture adds foreignJournal only when nonempty.
Modelled providers may rerun during stepping; explicitly seal for historical
replay. A failed guest commit cannot be automatically undone by the core;
preflight all writes, journal actual audit IDs, mark failures nonreplayable.
Provider contract trust and secret capture restrictions still apply.

The optional CConnectorLibc provider invokes real Linux libc via existing
qualified Foreign Runtime: strlen, strcmp, memcmp, canonical copied values.
AIX32/64 guest representation is preserved in opaque bytes; no claim of native
AIX vendor ABI, XCOFF or AIX libc. Old nine-symbol native path unchanged.
C90/C95 integer literal candidate selection now differs from C99+:
AIX32 4294967295 decimal selects unsigned long in C90 and signed long long
in C17; AIX64 selects signed long. Preprocessor integer semantics are a
separate model, not fully C90 qualified. Vendor typedef ranks provisional;
floating point and unions remain unsupported; no AIX power-double alignment.

Tests: connector_integration_test.rex, literal_dialect_test.rex, and optional
connector_native_test.rex, connector_openssl_test.rex, foreign_libc_test.rex.
Actual published provider source was verified by Git blob SHA; no compiler
or duplicate digest implementation used. The source regression gate remains
independent of host libraries save for the source-only shared fixture.

## v0.26 — checked C library and parser coverage

Architecture: Tom Dyer. Implementation: ChatGPT. Source executes directly
in ooRexx; the product and these tests invoke no C compiler.

* Parser syntax lookahead is token-kind-aware: the contents of string
  tokens cannot masquerade as punctuation, keywords, cast type names, or
  operators. The Cornerman report (REQ-00015769) has direct regressions.
* Explicit compatible variadic declarations for the already modeled
  printf, sprintf, snprintf, scanf and sscanf dispatch to the checked
  builtins. Return type, fixed argument types and pointee qualification
  are validated. Guest variadic definitions, va_list, and indirect
  variadic calls remain unmodeled; no native symbol is inferred from a
  declaration.
* C-locale (ASCII byte model) ctype classification and case conversion:
  isalnum, isalpha, isblank, iscntrl, isdigit, isgraph, islower, isprint,
  ispunct, isspace, isupper, isxdigit, tolower, toupper. Classification
  returns zero or one; preserves input taint. Invalid values other than
  EOF or unsigned-char values raise UB_CTYPE. No non-C locale support.
* Checked strncpy, strchr, strrchr, strstr and strdup. String searches
  return actual guest pointers and validate termination. strncpy reads
  at most its bound, zero-fills as required, checks destinations before
  writing and refuses overlap. strdup uses guest allocation, copies
  provenance and supports the existing malloc fault coordinate.
* stdio.h, stdlib.h and string.h expose the selected dialect's size_t
  through the guarded stddef.h model.
* fgetc, getc and fgets now work on virtual files as well as stdin.
  They retain virtual file provenance, read cursor and EOF/error state,
  never open host files, preflight fgets writes, and accept an exact
  virtual I/O error injection. Short-transfer injection remains limited
  to fread/fwrite.

Run `rexx library_coverage_test.rex` for 48 new assertions. The test
covers the reporting defects, compatible and incompatible prototypes,
string bounds/overlap/lifetime, file input and fault injection.

Known gaps: arbitrary const-pointee guest definitions and local pointer
declarations, nested character-string aggregate initialization,
fprintf(stderr), qsort, general guest varargs, floating-point and unions.
The full external corpus includes UB and GNU extensions; its agreement
rate is not a claim of percentage conformance to ISO C or GCC.

External corpus: 180 agreements / 220 (81.8%), 40 explicit refusals,
zero incorrect results. v0.25 had 178 agreements. The external
evidence includes original source and expected-output digests.

Final source gate: 1049 PASS records, zero failures, including the
separate-process cold evidence comparison. Generated witnesses: 175 scan
and 338 AIX integer cases. Native gates: 14 shared libc, 27 shared OpenSSL
and 33 legacy libc checks. All pass.

## v0.27 — compound literals, pointers to arrays and initializer coverage

Architecture: Tom Dyer. Implementation: ChatGPT (Luna). All guest code
runs directly in ooRexx; neither the product nor these gates invokes a
guest-language compiler.

* C99+ scalar, struct and array compound literals: mutable lvalues,
  designated initializers, postfix members and indexes, address-of,
  inferred outer array extents and zero filling. Storage is allocated
  per lexical scope and source site, not per expression evaluation:
  a backward goto within a still-live block reinitializes the same object.
  File-scope literals live in the global scope; locals expire at block
  exit, including implicit conditional/iteration blocks. The separate
  condition scope lasts through a whole selection/iteration statement.
  Tests verify dangling-pointer refusal after leaving an implicit body,
  returning a local address, and leaving an explicit block.
* Pointer-to-fixed-array declarators, parameters and arrays of pointers
  to arrays. Pointer arithmetic uses the existing typed region model:
  both dimension bounds and incompatible implicit pointer conversions
  checked. This is not a general recursive C declarator grammar.
* Character-string initializers for nested arrays and struct members,
  with exact-size omission of the terminating zero, zero filling, and
  refusal if the string data exceeds the array. Optional braces and
  inferred ordinary character-array extents are supported.
* Single-value scalar brace initializers, including nested scalar members.
* The compound storage is an ordinary audited guest cell: member writes
  have exact last-writer IDs; deterministic cold freeze/replay verified.
  Type-only inspection with parenthesized sizeof does not initialize it.

Run aggregate_coverage_test.rex for 35 focused assertions. Unsupported
or partially modeled: general brace elision, multi-component designator
paths, compound literals in local static initializers, VLA compound
literals, C23 compound-literal storage specifiers, const-qualified
pointees, pointer-to-whole declared array with unary &, unparenthesized
sizeof followed by a compound initializer, general declarator grammar,
unions, floats and guest variadics. The inherited global initializer
checker is not a complete static constant-expression constraint checker.
The engine refuses unmodeled cases rather than claiming full C
conformance.

External independent corpus: 183/220 exact agreements (83.2%), 37
refusals, zero wrong outputs, no regressions against v0.26. Newly
passing cases: 00130 (pointer to array), 00149/00150 (compound
literal globals). This percentage measures that corpus, not full
language/ABI coverage.

Final source gate: 1084 PASS records, zero failures; separate-process
cold evidence comparison passed. Generated witnesses: 175 scan and
338 AIX integer cases; 14 native shared libc, 27 shared OpenSSL and
33 legacy libc checks, all passed.

## v0.28 — checked formatted output and input lengths

Architecture: Tom Dyer. Implementation: ChatGPT (Luna).
No guest compilation in execution, targeted or generated tests.

* Cornerman REQ-00015817: an unsigned byte promotes to int, so
  printf("%02x", byte) now correctly produces the two-digit hex
  representation. The modeled GCC-compatible format policy accepts
  corresponding promoted signed/unsigned integer types only when
  the value is representable in both. This is a deliberately documented
  compatibility policy, not a blanket claim of strict ISO printf
  argument-type conformance. Negative signed-to-unsigned, nonrepresentable
  unsigned-to-signed and distinct-rank/width mismatches are refused.
  Even in AIX32 an int is not a long.
* printf/sprintf/snprintf integer length modifiers h, hh, l, ll, z, t,
  j, with argument promotion followed by conversion to the requested
  type. z/t/j use the guest ABI's modeled size_t, ptrdiff_t and intmax_t.
  scanf/sscanf add z/t/j and still require exact destination pointer
  type. C90/C95 reject C99-only modifiers.
* Integer sign/space, alternate octal/hex prefixes, zero and left
  padding, precision including zero-value suppression, dynamic signed
  int field width and precision, and bounded string precision.
  Negative dynamic precision is treated as absent; negative width
  means left alignment. Width and precision retain resource limits.
* A bounded %s reads only the needed bytes, not an entire string:
  its read span, taint and overlap check are based on actual bytes
  touched. This permits valid non-terminated arrays within the
  precision, and refuses out-of-bounds, tainted format, %n, overlap,
  readonly destination, and undersized output buffers.
* snprintf returns the would-have-written length, truncates writes
  and supports a null destination with size zero. Formatting is completed
  before output-buffer commits, with checked guest writes.

Run format_coverage_test.rex (45 focused assertions) and
format_generated_test.py (200 seeded independent Python arithmetic
witnesses). Existing regression, input, AIX and native connector gates
are retained. Replay recipes are version pinned; earlier recording
views remain readable.

Not implemented: floating formats, wide strings, positional arguments,
general guest variadic functions, %p address formatting, locale-specific
formatting, native printf calls, full strict ISO dialect constraints.
The integer format policy deliberately does not accept arbitrary
same-width C types or attempt to expose a raw host pointer.

Final independent external suite (same 220 programs as v0.27):
184 agree, 36 explicitly refused, zero wrong accepted results (83.64%).
One previous refusal (00215.c) now agrees; no previous agreement regressed.
Generated witnesses: 175 scanner, 338 AIX32, 200 formatter, zero failures.
Native connectors: 14 shared Foreign Runtime, 27 OpenSSL, 33 libc checks.
Source regression gate: 1129 PASS lines, exit 0, including independent
cold evidence from separate ooRexx processes. Total 1916 passing
assertion/case/check reports across source, generated and native gates
(not a count of distinct ISO requirements). External corpus counted separately.

## v0.29 — declaration-time layout and aggregate initialization

Architecture: Tom Dyer. Implementation and source-only qualification: ChatGPT.

* ABI-aware constant sizeof(type) and _Alignof(type) use the same integer,
  pointer, array and struct layout implementation as execution. This includes
  declaration-time array bounds and enum constants, and constant bounds
  crossed by goto. Linux LP64 and AIX ILP32/LP64 are checked separately.
* C11/C17 _Static_assert at file, block and member-declaration scope; C23
  static_assert with an optional message, and alignof spelling. Failed
  assertions refuse during parsing, even in a function never executed.
  The virtual stdalign.h exposes the modeled alignment operator.
* Top-level const on integer scalar parameters is retained inside the
  function body and does not change the compatible function signature.
  Initial assignment precedes protection; subsequent writes are refused.
  Pointee qualifiers in guest definitions and const pointer objects remain
  explicitly outside this increment.
* Brace-elided, wholly flat sequences of integer constant expressions in
  structs, nested arrays and arrays of structs are grouped by the actual
  aggregate layout, including inferred outer bounds and zero fill of
  omitted trailing subobjects. Excess elements are refused, preserving the
  previous diagnostic category. Mixed brace/designator/nonconstant elision
  is not generalized; existing explicit-brace paths remain unchanged.

The declaration-time constant-expression subset is not a complete ISO
constraint checker (notably sizeof(expression) is not newly added here).
Alignment queries do not implement _Alignas/alignas storage placement.
GNU forward enums, unions, float, wide strings and general variadics
remain coverage targets, not silently accepted.

Source-only regression: 1165 PASS reports including 36 new focused
declaration checks and cold evidence identical in independent processes.
Generated scanner (175), AIX32 (338), and formatter (200) witnesses
all pass: 1878 local source/generated PASS reports in total. Real native
Foreign Runtime/OpenSSL dependencies were not restored after workspace
maintenance; those unchanged integration gates remain in the Autobuild
manifest and must run there before publication. No customer code compiled.

External qualification: exact prior 220 inputs and expected outputs were
recovered from c-testsuite and matched the v0.28 SHA-256 ledger in every
case. A preliminary run agreed on 185, refused 35. After preserving the
existing excess-struct-initializer diagnostic category, the final
20-second watchdog run agreed on 185, refused 34, timed out on 00040.c,
and returned zero incorrect accepted results. A single-worker 20-second
retry of 00040.c also timed out. 00205.c (flat aggregate initializers)
now agrees; all 184 prior agreements still agree. 185/220 = 84.09%
corpus agreement, not a full GCC conformance percentage.
Long-watchdog diagnostic rerun of 00040.c (75-second cap) reached the
expected LIMIT_STEPS refusal at line 12 in about 21.05 seconds, with no
host error. Keep the 20-second timeout in the primary results rather
than silently replacing it; every external case therefore either agrees
or refuses on the longer diagnostic run.

## v0.30 — declared integer unions

Architecture: Tom Dyer. Implementation and qualification: ChatGPT.

* Named/anonymous union types with integer and Boolean scalar members,
  forward tags and lexical scoping; same-tag struct/union mismatches refused.
  Union size is maximum member size rounded to maximum alignment, using
  the same target layout as structs and arrays.
* Every declared union has one shared physical byte vector. Member
  reads and writes reinterpret those bytes using the guest's byte order;
  signed/unsigned interpretations, smaller reads, character representation
  views, memcpy, nested declared objects and arrays of unions are covered.
  First-member and single designated initializers, zero initialization,
  aggregate copy, by-value argument/return and pointer-to-union access
  are covered.
* Every constituent byte has its own writer event, including character
  aliases. Unsequenced conflicting accesses across members or byte
  views are detected using the identical backing event address; taint,
  bounds, lifetime, Boolean representation and partial initialization
  checks remain active. Copy preserves indeterminate bytes and the
  original object remains independent. A narrower typed store invalidates
  remaining bytes conservatively, rather than guessing their unspecified
  values; a subsequent wider read refuses if they are indeterminate.
* Bench snapshots expose member views (internal nominal type IDs use
  the existing aggregate descriptor family). Read-after-write provenance
  is linked to the actual byte writer and cold replay is deterministic.

Limits of this increment: no pointer/array/aggregate-valued union members,
anonymous member promotion, bitfields, heap-allocated union views, or
taking a union member address. A pointer to the declared union itself
and a character representation view of the whole union are supported.
Do not interpret this as complete C union conformance.

40 focused union assertions and 150 seeded independent Python byte-oracle
cases on Linux LP64, AIX32 and AIX64, with no compiler. All pass.
External C corpus: exact prior 220 source and expected-output SHA-256
hashes verified. 186 agree, 33 refuse, one 20-second watchdog timeout
(00040.c, same as v0.29). Newly agreeing case 00042.c; zero wrong accepted
outputs and no previous agreement lost (84.55% of this corpus, not full C
language conformance). Native connector gates run using recovered,
Git-verified Foreign Runtime 0.22.6 binary and class: 14 shared native,
33 legacy libc, 27 OpenSSL assertions, all pass.
Full source regression: 1205 PASS lines, exit 0, including independent
cold evidence from separate ooRexx processes. Generated: 175 scan, 338
AIX32/64 arithmetic, 200 formatting, 150 union, all pass. Native 74
checks pass: 2142 passing assertion/case/check reports across local
source, generated and native gates (not distinct ISO requirements).
The 00040.c long-watchdog diagnostic rerun reached LIMIT_STEPS at line
12 in 20.83 seconds; the original timeout remains in the primary ledger.
No customer C source was compiled.

## v0.31 — addressable scalar and pointer union members

Architecture: Tom Dyer. Implementation and qualification: Luna / ChatGPT.

* Declared integer and pointer union members have addressable lvalues.
  Direct scalar pointers, pointer-to-pointer, nested declared union objects,
  arrays of unions, explicit union/member casts and reverse casts at the
  element's base address share physical storage. Character views of a
  member are bounded by that member, not the enclosing allocation.
* Member identity resolves to the owning declared union's address; distinct
  members compare equal at offset zero. Scalar one-past pointers cannot
  be dereferenced. Expiration, unsequenced conflicting physical byte accesses,
  and overlapping memcpy are refused.
* Pointer representations carry the existing symbolic pointer-token fragments
  in each byte, with guest endianness and width. Union copies and memcpy
  preserve fragments. Null representations remain null; fabricated or
  damaged nonzero pointers without intact provenance refuse, and expired
  referents remain expired. No host memory address is exposed.
* The integer narrow-store invalidation policy and original byte-level
  provenance remain unchanged.

Limitations: arrays and aggregate-valued union members, anonymous member
promotion, heap-backed unions and bitfields remain unsupported. Conversion
of character-view pointers back to enclosing aggregate types is not fully
modeled. The ABI evidence is for modeled Linux LP64 and AIX32/64 integer
profiles; no general native AIX claim. This increment continues the recovered
unpublished v0.31 work and adds three array-element conversion witnesses.


Final independent corpus rerun: 186/220 exact agreement (84.55%),
34 explicit refusals, no incorrect accepted results, no lost agreements,
no watchdog timeout. All 220 source and expected-output digests match the
v0.30 ledger. Case 00040.c now reports LIMIT_STEPS within the same 20-second
watchdog; no additional language agreement is claimed. Final generated
gates: 175 scan, 338 AIX integer, 200 formatting, 270 union = 983.
Native provider checks: 33 legacy, 14 shared libc, 27 shared OpenSSL = 74.
Final source-only regression: 1,230 PASS lines, exit 0, including 65
focused union assertions and identical separate-process cold replay
evidence. Total: 2,287 passing assertion/case/check reports across source,
generated and native gates, not unique ISO C requirements. All C test
programs execute as source under ooRexx 5.3.0 r13938; no customer C code
compiled.

## v0.32 — aggregate union member views

Architecture: Tom Dyer. Implementation and qualification: Luna / ChatGPT.

Declared union members can now be fixed-size arrays (including nested
arrays), structures, or nested unions. The recursive typed views share a
single physical byte vector: field/element byte offsets use the guest
alignment and size model; independent member values are never fabricated.
Union-backed array regions resolve pointer identities to a common physical
allocation while retaining their own logical bounds and lifetimes.
Character views, direct array decay, addressable structure members,
structure assignment to a union view, union copies, and memcpy preserve
physical byte aliases and symbolic pointer provenance. Scalar writes inside
an aggregate do not invalidate adjacent fields. A direct narrower union
member store or initialization still invalidates the unrepresented tail.
Indeterminate padding and bytes remain refuse-on-observation; no value is
invented for them.

The focused gate checks multidimensional arrays, initializers (including
strings and designators), common storage, aligned structure offsets, nested
unions, partial initialization, copies, provenance, dangling references,
overlap, unsequenced conflicting aliases and cold replay. Independent
Python byte oracles cover Linux LP64 and modelled AIX32/64 byte order and
pointer widths without compiling customer C.

Remaining limitations: no heap-backed typed union view, anonymous member
promotion or bitfields. The existing natural integer ABI model is not a
general native AIX layout qualification. There is no full C effective-type,
active-member, padding or pointer-cast conformance claim.

Final qualification on ooRexx 5.3.0 r13938: 1,273 source regression
PASS reports, including 108 focused union assertions and exact cold
evidence in independent processes. 175 scan, 338 AIX arithmetic, 200
format and 480 union generated witnesses (1,193 total), plus 74 real
native connector checks (33 legacy Foreign Runtime, 14 shared libc,
27 OpenSSL). Total 2,540 passing reports, not distinct ISO requirements.
The generated union gate uses a persistent source-only witness with a
fresh engine per case; the separate Bench API and journal gates remain
in the full source regression. The initial Bench-backed generated rerun
was interrupted after switching to the faster source-only witness.
No customer C code was compiled.

Independent compatibility: 186 exact agreements out of the same
220 pinned c-testsuite programs (84.55%), 33 explicit refusals and
one 20-second watchdog timeout (00040.c). No wrong accepted results,
no prior agreement lost; all 220 source and expected-output digests match
the previous ledger. The watchdog timeout remains in the primary report.
Isolated rerun of 00040.c using a 60-second diagnostic watchdog
returned LIMIT_STEPS at line 12 in 18.167 seconds (exit 1). This does
not replace the concurrent run's timeout entry.

## v0.33 — heap union views, anonymous aggregates and integer bitfields

The C source interpreter now uses a single physical representation for
typed heap-backed union views and their scalar, array, structure and
pointer members. Heap union views cache identity by allocation, byte
offset and type; byte accesses share the allocation's ownership, writer
history, pointer provenance and lifetime. Direct access, pointer-to-member
access, casts, arrays, nested aggregate members, assignment, memcpy and
realloc are exercised. A freed or superseded allocation is not revived by
holding a view.

Anonymous structure and union declarations promote nested names without
duplicating storage. Positional and promoted designated initialization,
address-taking of ordinary promoted members, sizeof, nested access and
heap backing are modelled. Duplicate promoted names are refused.

Signed and unsigned int bitfields now occupy actual bits in physical
bytes. Allocation units, named and unnamed fields, zero-width boundaries,
mixed ordinary members, signed extension, unsigned width truncation and
integer promotion are implemented. Bitfield reads and writes link to the
physical byte audit trail; a per-byte known-bit mask preserves initialized
bits across partial stores, aggregate assignment, memcpy and realloc.
An unknown bit is never silently zero-filled on a read. Byte and field
aliases observe the same representation. A bitfield itself is not
addressable and cannot be used as a sizeof operand.

The bit allocation rule is a model of natural int allocation units,
with little-endian Linux and big-endian AIX32/64 bit order. It is not
native AIX compiler qualification; alignment pragmas, packed attributes,
non-int base types, and additional implementation-specific bitfield
layout rules remain unqualified. Byte-level conflict checking is
conservative when separate bitfields share a physical byte. Padding
and unspecified bits are not given invented values; the interpreter
does not claim complete effective-type or object-representation semantics.

No customer C is compiled. Tests are executed by ooRexx; Python generates
independent expected byte and bit values for the three modelled profiles.

Independent c-testsuite qualification: 187/220 exact agreements (85.00%),
33 explicit refusals, no wrong accepted outcomes, no watchdog timeouts,
and no previous agreement lost. All 220 source and expected-output SHA-256
digests match the v0.32 ledger. New agreement: 00046.c (nested anonymous
aggregates). This is the pinned external suite's measured result, not an
estimate of complete ISO C or GCC compatibility. The final diagnostic
revision was tested with a complete second run of the same corpus.

The final qualification uses ooRexx 5.3.0 r13938 and the published shared
Foreign Runtime v0.22.6 and crypto connector dependencies. Generated
witnesses: 175 scan, 338 AIX arithmetic, 200 format, 660 aggregate
representation (1,373 total), all passed. There are 167 focused union
and bitfield assertions in the source gate, versus 108 in v0.32.
Native connectors pass 74 checks (33 legacy, 14 shared libc, 27 OpenSSL).
The final full source regression returned 1,332 PASS reports, including
66 Bench API assertions and exact cold evidence in separate ooRexx
processes. Total: 2,779 passing reports (not distinct ISO requirements),
239 more than v0.32. All gates completed with zero failures.

## v0.34 — finite floating point, guest varargs and callback libraries

The source engine now evaluates binary32 and binary64 finite floating-point
values using explicit IEEE-754 bit representations and exact integer-rational
arithmetic in ooRexx. Decimal literals, default promotions, conversions,
basic arithmetic, comparisons, signed zero, subnormal values, and nearest-even
rounding are implemented. Typed byte access uses the selected target endian
order; floating values can occupy Linux aggregate and heap storage and union
views. This does not use host C evaluation of customer source.

The virtual math.h provides sqrt, fabs, floor, ceil, trunc, round, sin, cos,
tan, exp and log (including supported float variants). Square root uses an
exact midpoint check; transcendental functions use bounded high-precision
approximations, not a universal correctly-rounded libm claim. printf-family
fixed-point %f/%F formatting is supported, including precision and rounding.
NaN, infinity, non-finite results, long double, hexadecimal floating literals,
floating scanf and %e/%g remain outside the qualified subset. AIX scalar
floating byte order is represented, but floating aggregate layout (including
conservatively refused nested float pointer field types) is not qualified.

Guest variadic definitions and indirect variadic calls use typed argument
frames. stdarg.h supplies opaque automatic va_list cursors, va_start,
va_arg, va_copy and va_end, including recursive calls, default argument
promotions, checked exhaustion, wrong types and ended cursors. Cursor
identity and argument values participate in audit/replay. This is not a
native ABI va_list representation; passing va_list by value, its byte
layout, vprintf-family functions and enforcement of va_end at every frame
exit are not qualified. Type mismatch checking is deliberately conservative.

qsort and bsearch execute guest C comparators, using qualified const void *
callback signatures and bounded, validated memory views. Swaps preserve
pointer provenance and physical byte initialization. Comparator mutation of
the sorted/searched allocation is refused by the audit gate. Sort/search
are bounded to 256 elements and 10,000 bytes; broader const-pointee
declarations and arbitrary qualified indirect signatures remain unqualified.
This is source-level execution, not host-native callback forwarding.

The interpreter's existing provider contracts are unchanged by this release;
Doors remains separate and no competing C++ or Doors package is shipped.

Independent qualification: 194/220 exact agreements (88.18%) on the same
pinned c-testsuite corpus, up from 187/220 (85.00%). New agreements:
00113, 00119, 00123, 00140, 00174, 00175, and 00195. All 220 input and
expected-output SHA-256 digests match v0.33. The primary six-worker run
recorded 24 explicit refusals and two watchdog timeouts (00040, 00041),
zero wrong accepted outcomes, zero harness errors and zero prior agreements
lost. An isolated single-worker 20-second retry refused 00041 with
LIMIT_STEPS and again timed out 00040. Both ledgers are retained; neither
timeout is silently converted into a passing result. The score is for
this test corpus only, not percentage coverage of all ISO C or GCC.

A 60-second diagnostic watchdog for 00040 returned LIMIT_STEPS at line 12
in 24.565 seconds; exit 1. The primary report retains its timeout.

Qualification on ooRexx 5.3.0 r13938: 1,383 source regression PASS
reports including 51 new focused floating, vararg and callback assertions;
1,553 generated witnesses (338 AIX integer, 200 integer format, 175 scan,
660 aggregate representation and 180 new numeric/callback witnesses);
74 real native connector checks. Total 3,010 passing reports, not distinct
ISO requirements. The independent suite is measured separately. No customer
C source was compiled.

## v0.35 — mixed aggregate initializers, qualified pointers, C11 generic selection,
## nested function-pointer declarators, wide text and fprintf

Mixed brace-elided and explicitly braced aggregate initialization is now
grouped by the actual type shape. Runtime expressions are classified
without evaluating them during grouping; whole struct expressions and
character-array string initializers occupy one subobject. Inferred
aggregate array extents are derived from the grouped list and omitted
subobjects are zero-initialized as before. Initializer expression execution
still occurs once per supplied value in the engine's deterministic order.
General chained/overlapping designators, GNU range designators, flexible
array initializers, empty structures and full C effective-type semantics
are not claimed.

Const-qualified scalar/void pointees now have non-owning typed read-only
views, while physical backing objects retain their own mutability, bounds,
and writer identity. Local/global scalar pointer declarations, top-level
const pointer objects, qualified guest definitions and qualified indirect
calls are implemented for this subset. The type conversion gate refuses
implicit loss of const. An explicit cast may remove the view qualification,
but it cannot make genuinely const storage mutable. Memory and native
connector destinations enforce const before their byte views are created.
Const-qualified aggregate pointees, nested pointer qualifiers, const
typedef declarators, combined parameter qualifiers and arbitrary member
qualifiers remain outside the qualified subset. Prototype parameter
metadata is preserved for the shared native connector contract.

Outer parameter-array qualifiers and constant static minimum bounds are
modeled; bounds remain checked even when the function body would not access
the last required element. Minimum bounds declared in an earlier prototype
are retained. Volatile pointer parameters execute through audited reads
and writes (no optimization or physical hardware model); restrict and
unspecified VLA parameter prototypes can be parsed, but corresponding
definitions fail closed. Full variable-length or multi-level qualifier
semantics and complete dialect-specific constraint checking are not claimed.

Nested declarators for functions returning function pointers, and pointers
to those functions, preserve the full symbolic signature through returns,
indirect calls, and null callback refusal. This is not a general rewrite of
the ISO C declarator grammar; other complex derived declarations remain
unqualified.

C11 _Generic chooses a compatible association from the controlling
expression's type without evaluating the controlling expression or the
unchosen branch. Arrays and functions decay in the controlling expression,
top-level lvalue const is removed, and the chosen expression retains
its value/lvalue/function behavior. Duplicate modeled association
types and missing matches refuse. This is runtime/type-only selection;
full compile-time constraints for unselected expressions and all constant
expression contexts remain unqualified.

Linux LP64 wide literals and wchar_t (signed 32-bit integer) support
validated UTF-8 scalar decoding, Unicode scalar escapes, adjacent wide
string concatenation, readonly literal storage, array initialization,
wide character constants and exact code-point storage, independent of
the host's locale. Numeric Unicode escapes are accepted for scalar
values in this model (not a claim of full UCN lexical constraint
conformance); mixed narrow/wide concatenation, wide I/O, wchar.h's other
functions and native AIX wide execution character sets are not qualified.
The lexer explicitly refuses wide literals on non-qualified profiles.

fprintf has a virtual FILE prototype, supports direct and symbolic
function-pointer calls, and delegates to the same checked format engine.
stdout appends to the engine's captured output; files use the existing
audited virtual file writer, including taint and short-write/refusal
behavior. It never opens a host file. stderr and other stream APIs are
not newly provided. Existing format mismatch, %n policy, bounds, lifetime,
and uninitialized-byte diagnostics remain active.

Doors and the C++ interpreter remain independent; no changes to either
component or the shared provider contract are shipped.

Independent qualification: 200/220 (90.91%) exact agreements against
the same pinned c-testsuite corpus, up six from 194/220 (88.18%) in v0.34.
New agreements: 00050, 00124, 00162, 00189, 00219 and 00220.
All 220 input and expected-output SHA-256 digests matched the v0.34 ledger.
No wrong accepted outcomes, no lost prior agreements. The primary
four-worker run recorded 19 explicit refusals and one 20-second watchdog
timeout (00040); 00041 returned LIMIT_STEPS within the primary run.
Remaining refusals include deliberate diagnostics for uninitialized reads,
incompatible format argument types, pointer bounds, negative signed shifts
and effective-type violations, as well as unsupported constructs. A
controlled refusal is not counted as an exact agreement. This percentage
is a property of the pinned corpus, not a percentage of all C or GCC.

Isolated diagnostic of 00040, using a 60-second watchdog, returned
LIMIT_STEPS at line 12 in 24.402 seconds, exit 1. The primary watchdog
timeout remains recorded rather than being replaced by a pass.

Qualification on ooRexx 5.3.0 r13938: 1,448 full source regression PASS
reports (including 65 new focused assertions) and four supplemental
semantic recipe/Bench/replay PASS reports, for 1,452 source/replay reports.
Generated witnesses: 338 AIX integer, 200 integer format, 175 scan,
660 aggregate representation, 180 numeric/callback and 255 new semantic
witnesses, total 1,808. Native connector checks: 33 legacy Foreign Runtime,
14 shared libc and 27 OpenSSL, total 74. Grand total 3,334 PASS reports,
not distinct ISO requirements. Independent corpus results are counted
separately. The former const-address refusal witness now expects its
defined result; write-to-const witnesses continue to refuse. A second
old unsupported-pointee test now exercises a defined qualified parameter
read. No customer C source was compiled.

## v0.36 — a defined program that was refused, enumerations of the Linux ABI, the GNU flavour

Architecture: Tom Dyer. Implementation to v0.35: Luna / ChatGPT. Implementation of v0.36: Claude
(Fable 5.2), who continues this line while Luna is short of usage. Written by: Claude (Fable 5.2),
28 December 2026. The design is not changed: source only, no compiler, a refusal by name before a
wrong answer.

Wrong answers of v0.35, found against gcc 13.3 and mended. Both are about enumerations. The
interpreter models the Linux LP64 ABI; there GCC documents that an enumeration without a negative
enumerator is compatible with unsigned int, and v0.35 took every enumeration as int.

- `enum E {A, B}; enum E e = A; e - 1 < 0` gave 1; gcc gives 0. The enumerators stay int, so
  `A - 1 < 0` is 1 in both.
- A bit-field of such an enumeration (`enum E c : 8;` holding 149) gave -107; gcc gives 149.

An enumeration with a negative enumerator stays int. On the AIX ABIs nothing is changed: not
qualified there.

A defined program that v0.35 refused: a function with a result type that runs off its end. C17
6.9.1p12 makes that undefined only when the caller uses the value. `f();` as a whole statement now
runs. A use of the value (`int y = f();`, `return f();`) is refused as before with UB_RETURN.

The GNU flavour, src/CDialectGnu.cls, a subclass of CDialect with the name "gnu" on the linux-lp64
ABI. The architect's decision of 28 December 2026: answers that only GCC defines belong in a named
flavour, never in the default. The ISO flavour takes none of the following and refuses each as before.
A flavour takes an extension by name, `dialect~extension(name)`; one can be left out with
`.CDialectGnu~new("c17","attribute")`, and another flavour can take another set by subclassing.

- attribute: `__attribute__((..))` and `__extension__` are passed over. An attribute that changes
  layout, linkage or the order of execution (packed, aligned, mode, vector_size, cleanup, constructor,
  destructor, alias, weak, section, transparent_union and their kin) is refused by name.
- forward-enum: `enum E;` and `enum E *p;` before the definition. A later definition with a negative
  enumerator is refused by name.
- statement-expression: `({ .. })`. Its value is the value of its last statement when that is an
  expression. A jump out of it (return, break, continue, goto) is refused by name:
  GNU_STATEMENT_EXPRESSION. Its type where it declares names is not modeled for sizeof and for a
  conditional.
- void-conditional: `c ? f() : g()` where one side is void; the whole is void.
- builtin-expect: `__builtin_expect(e, hint)` gives e as long.
- Predefined: `__GNUC__` 13, `__GNUC_MINOR__` 3, `__x86_64__`, `__linux__`, `__LP64__`, `_LP64`.

Not in the flavour yet: what the standard leaves undefined and the machine answers (a pointer below
its array, a read of an object never set, size_t for %d, a shift of a negative value, access through
another type). Each needs its own named extension and its own evidence; none is taken silently.

witness.rex: `C_FLAVOUR=gnu` in the environment asks for the GNU flavour. Without it the protocol and
the answers are those of v0.35.

Evidence on ooRexx 5.3.0. run_tests.sh exit 0: the 1448 PASS lines of v0.35 and 26 of
gnu_flavour_test.rex, whose 12 expected values of running programs were checked against gcc 13.3.
The ten other tests of integration.json pass unchanged. The public c-testsuite, 220 cases: ISO flavour
201 agree, 19 refused, 0 wrong (v0.35: 200); GNU flavour 202 agree, 18 refused, 0 wrong. Of the 19
refusals of the ISO flavour, 8 are programs that gcc's sanitizers or the standard call undefined
(00032, 00141, 00144, 00178, 00179, 00184, 00200, 00217).

Open after v0.36: 00040 and 00041 (step budget), 00204 (long double in printf), 00209 (const pointer
to an incomplete struct), 00210 (packed; a function pointer through void*), 00213 (a jump out of a
statement expression), 00214 (an integer made a pointer), 00216 (empty struct), 00025, 00103.


## v0.37 — const pointers to structs

Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT. C v0.36: Claude
(Fable 5.2). C v0.37: Muse.

`const struct S *p`, `const struct S s = {...}`, const struct by value and
`const char *const *v` now run. Read-only propagates through nested struct
and array members: writes via `p->x`, `p->in.y`, `p->a[i]`, `(*p).x`,
whole-object assignment, increment, and discarding const via `&p->x` are
refused by name (TYPE_CONST), never silently accepted. New
const_struct_test.rex (12 checks) is in run_tests.sh.


## v0.38 — clock

Architecture: Tom Dyer. C to v0.35: Luna / ChatGPT. C v0.36 and sphere:
Claude (Fable 5.2). C v0.37–v0.38: Muse.

`<time.h>` added: `time_t`, `clock_t`, `CLOCKS_PER_SEC`, `time`, `clock`,
`difftime`. Deterministic by default: `time()` starts at 0 (or the host
start value) and advances one second per call; `clock()` steps 1000.
The host may opt in to the real clock before the run with
`engine~setClock("real")`; guest code cannot. `engine~clockStart` reports
the start actually used, so a real run can be replayed deterministically
with `engine~setClock("deterministic", start)`. Bad mode refused by name
(`CLOCK:`). `clock_test.rex`: 9 checks.

## v0.39 — struct tm, integer-made pointers, declared library functions

Architecture: Tom Dyer. C to v0.35: Luna / ChatGPT. C v0.36 and sphere:
Claude (Fable 5.2). C v0.37–v0.39: Muse.

`<time.h>` completed: `struct tm`, `gmtime`, `localtime`, `mktime`,
`asctime`, `ctime`, `strftime`. Calendar is proleptic Gregorian, computed
in the interpreter; no host clock or timezone is consulted. `localtime`
and `ctime` are UTC (`%z` is `+0000`, `%Z` is `UTC`), so a deterministic
run stays deterministic; that is the named limit. `gmtime`/`localtime`
return the one static `struct tm`, overwritten by each call as C
specifies; `asctime`/`ctime` return one static string. `mktime`
normalises out-of-range fields and writes the normalised fields back
(`tm_isdst` 0). `strftime` supports the usual conversions including
ISO week (`%G %g %V`), week numbers (`%U %W`), `%-d %_d %e` padding
flags and `%s`; an unsupported conversion or an out-of-range field is
refused by name, and a too-small buffer returns 0 writing nothing.
Years 0..9999; outside that, `RANGE:` by name. `tm_test.rex`: 13 checks,
expected values checked against gcc with TZ=UTC.

Two refused external cases now run. 00025 declares `int strlen(char *);`
with no header: a guest declaration of a catalogue library function now
links to the modelled function and the result is converted to the
declared return type (the variadic printf family keeps its strict
qualifier check). 00214 (GNU flavour) casts an integer to `void *`: an
explicit integer-to-pointer cast now makes an integer-made pointer whose
address is the integer — arithmetic, comparison and casting back work,
a dereference is refused by name (`UB_INTPTR:`), and an implicit
integer-to-pointer assignment is still refused.


## v0.40 — abstract declarators, packed and empty structs, long double

Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT. C v0.36: Claude
(Fable 5.2). C v0.37-v0.40: Muse.

Abstract and parenthesised declarators run: `int f(int (), int)`,
`int f(int (*[4])(int), int)`, `sizeof(int (*)(void))`,
`sizeof(int *[3])`, `int (*p)[3] = &a`, function and array typedefs
(`typedef int F(int);`), `_Alignas` on objects. `sizeof` a function
type and a struct-member `_Alignas` above the natural alignment are
refused by name. c-testsuite 00209 agrees in the GNU flavour; in ISO
it still refuses the forward enum by name, as before.

GNU flavour, each asked for by name in `src/CDialectGnu.cls` and
refused by name in ISO and when the extension is left out:
`packed-struct` (`__attribute__((packed))` on a struct or union, in
either position; no padding, alignment 1, nested packed, packed
bitfields contiguous, heap members at unaligned offsets; a
member-level packed attribute is refused by name), `empty-struct`
(`struct S {};` size 0 alignment 1, empty members, arrays of empty,
compound literals), `function-pointer-void` (a function pointer
through `void *` and back, the actual signature travelling with it so
a wrong cast back is refused at the call), `flexible-array` and
`zero-length-array` last members including GNU initialization past
`sizeof`, and `range-designator` (`[1 ... 5] = 9`, later designators
win). Designator chains (`.a.j = 5`) and repeated designators (later
wins) run in both flavours. 00210 and 00216 agree in the GNU flavour.

`long double` is the x86-64 80-bit extended type: 64-bit significand,
15-bit exponent, 16-byte object with 16-byte alignment, the x87 byte
representation in the low ten bytes (the six padding bytes are
written as zero and ignored on read; unnormal and pseudo-denormal
representations are refused by name). Arithmetic, conversions, struct
members, parameters, returns and `va_arg` carry it; `printf` takes
`%Lf %Le %Lg %La` (and `%f %e %g %a` for float and double) with exact
rounding, and a length that does not match the argument is refused
(`UB_FORMAT:`). The `l`-suffixed math functions and `<float.h>` are
modelled. `scanf` floating conversions and `strtold` are not modelled
and refuse by name. 00204 agrees in both flavours.

The v0.37 generated semantic case is fixed at its cause:
`const int a[static 3]` as a parameter adjusts to `const int *`, not
`int * const`, so `const int *p = a; _Generic(p, const int*: f(p),
default: 0)` runs. `const` on a typedef'd pointer qualifies the
pointer object (`const fptr table[3]`), and `sizeof` a const array
object works. semantic_generated_test.py passes (255 cases).

The default step budget is 250000 (was 100000; recipe and Bench caps
match), which 00204 needs: it is 160486 modelled steps of guest
`match` calls. `v040_test.rex` (48 checks) is in run_tests.sh.

Evidence on ooRexx 5.3.0: run_tests.sh exit 0, 1557 PASS lines,
0 FAIL (v0.39: 1508). Generated scan/AIX/format/semantic tests pass.
The public c-testsuite, 220 cases, run with C_SUITE_WORKERS=2 on this
machine: ISO flavour 203 agree, 16 refused, 1 timeout, 0 wrong
(v0.39: 202/17/1); GNU flavour 208 agree, 11 refused, 1 timeout,
0 wrong (v0.39: 204/14/2). At the default 8 workers on this
1.5-CPU machine 00204 and 00041 also time out (202/15/3 ISO,
207/10/3 GNU, still 0 wrong); the remaining timeout is 00040, the
step-budget case.


## v0.41 — statement-expression jumps, goto into a for-loop

Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT. C v0.36: Claude
(Fable 5.2). C v0.37-v0.41: Muse.

Statement expressions are completed in the GNU flavour, under the same
named `statement-expression` extension; the ISO flavour and a GNU
flavour with that extension left out refuse `({ .. })` as before. A jump
out of one now runs: `return`, `break`, `continue` and `goto` to a label
outside, from any position in the enclosing expression — a declaration
initializer, a call argument, a return value. Side effects before the
jump stand in order; the rest of the enclosing expression and statement
is not evaluated. A jump in a controlling expression belongs to the
enclosing loop or switch, never to the one it controls: a `break` in a
while test, a for initializer, test or increment, or a switch test
leaves the outer loop, and with no enclosing loop or switch it is
refused, as GCC rejects it. `goto` within a statement expression runs,
including into a loop in dead code, and out of a nested one to a label
in the outer one. Jumping into a statement expression — from outside or
from a sibling — and a case label inside one are refused by name
(`GNU_STATEMENT_EXPRESSION`), as GCC rejects both; labels and gotos
inside one are validated function-wide like any others. A statement
expression at file scope, and a jump out of one in a static initializer,
are refused by name. The type of one that declares names is modelled
for `sizeof`, a conditional and `_Generic` (a variable length array
declared in one is refused by name there); a labelled last expression
gives the value, a struct value is copied out before the scope closes,
and a pointer to a local of one dangles. As an lvalue only the form
with nothing but empty statements before the last expression is kept,
which is the form GCC keeps; any other is refused before its body runs.
This supersedes the v0.36 note that a jump out of `({ .. })` and its
type where it declares names were not modelled.

`goto` into a for-loop body runs, in both flavours: the initializer is
skipped, its declarations are made uninitialized (reading one refuses
`UB_UNINITIALIZED`, a VLA there refuses `GOTO_VLA`), and the loop then
runs its increment and test as usual; `break` and `continue` after entry
behave as in any iteration. This supersedes the v0.24 refusal of entry
into for-loop bodies. c-testsuite 00213, which needs both, agrees in
the GNU flavour; in ISO it still refuses the statement expression by
name, as before.

`v041_test.rex` (56 checks) is in run_tests.sh; the v0.36 jump-out
refusal witness and the v0.24 for-entry refusal witness now expect
their defined results. Evidence on ooRexx 5.3.0: run_tests.sh exit 0,
1614 PASS lines, 0 FAIL (v0.40: 1557). The other integration.json tests
pass unchanged. The public c-testsuite, 220 cases, run with
C_SUITE_WORKERS=2 on this machine: ISO flavour 203 agree, 16 refused,
1 timeout, 0 wrong (unchanged); GNU flavour 209 agree, 10 refused,
1 timeout, 0 wrong (v0.40: 208/11/1). The remaining GNU refusals are
undefined behaviour correctly refused (00032 pointer below its array,
00103 and 00217 access through another type, 00141 and 00144
uninitialized reads, 00178, 00179 and 00184 printf conversions that do
not match their arguments, 00200 left shift of a negative value) and
00041 at the step budget; the timeout is 00040, the other step-budget
case. No customer C source was compiled.


## v0.42 — long double input, step-budget performance

Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT. C v0.36: Claude
(Fable 5.2). C v0.37-v0.42: Muse.

Floating input runs, superseding the v0.40 note that scanf floating
conversions and `strtold` refuse by name. `scanf`/`sscanf` take
`%f` (float), `%lf` (double) and `%Lf` (long double), with `%e %g %a`
and their capitals, field width and suppression; a length that does
not match the destination is refused (`UB_FORMAT:`), as printf lengths
are. `strtof`, `strtod`, `strtold` and `atof` run, with end pointers
(including into a `const char *`, as the C library writes them; the
integer converters now do the same). The subject sequence is the C
one — sign, decimal digits with optional point and exponent,
hexadecimal float, `inf`/`infinity`/`nan` — and conversion is exact:
the digit string becomes a rational and is rounded once to the target
format, so a long double read is not a double read widened (`0.1`
reads as `0xc.ccccccccccccccdp-7`, a subnormal `1e-4950` as
`0x0.000000000000003p-16385`, both as gcc). Nonfinite values are not
modelled anywhere in this engine, so `inf`/`nan` input refuses by
name (`FLOAT:`) and overflow refuses (`UB_CONVERSION_RANGE:` in
scanf, `FLOAT_RANGE:` in strtold) rather than inventing `HUGE_VAL`;
a suppressed scanf conversion stores nothing and may consume them.
Underflow gives the subnormal or zero the exact value rounds to, and
the strto family sets `ERANGE` there. In the early dialect `%Lf`,
`%a`, `strtof` and `strtold` refuse as C99 (`DIALECT:`).
`v042_test.rex` (28 checks) is in run_tests.sh.

Step-budget performance was profiled on c-testsuite 00041 (primes to
5000) and 00040 (8 queens). The cause was not the budget number: at
v0.41 every audit event was a retained nine-element array, about 900
bytes per event, and long runs went quadratic in garbage collection
(primes to 1000: 13.2s with audit, 4.4s without; 00041 hit the audit
limit at 429560 steps after 18.3s). The journal is now stored packed
— length-prefixed fields in a mutable buffer with a fixed-width
offset index, about 50 bytes per event — and `auditEvents`
materialises the same rows on demand, cached, with `auditRow(i)` and
`auditCount` for single rows. Around it, hot paths that produce
identical steps, events and answers: plain-int cell read/assign
recording directly, scope lookup caching with invalidation on
declaration, resolved cells cached on variable nodes keyed by the
exact scope object, var/num binary operands evaluated inline, literal
spellings parsed once, a block declaring nothing (and containing no
compound literal, whose cell expires with its block) making no scope
in a plain run, statement dispatch that skips the
statement-expression control conversion when the subtree contains no
statement expression, unsequenced-effect checks skipped when no
WRITE occurred in the operand range, and the plain tick inlined.

The default budgets are raised on that evidence, not blindly:
00041 needs exactly 3562168 steps and 1660484 audit events and now
completes, returning 0, in about 18s on this 1.5-CPU machine
(v0.41 refused at the 250000 step budget); the defaults are
4000000 steps and 2000000 audit events, with recipe and Bench caps
raised to match (their defaults stay 250000, as those sessions trace
or journal every step). 00040 still does not complete: it is
1043102 `chk` calls over a heap `int` array, each access four byte
reads with provenance, and even the 6-queens form (18613 `chk`
calls) exhausts 2000000 audit events; the full case needs well over
100 million events and refuses `LIMIT_AUDIT` at 3718945 steps. That
is the named remaining limit: full per-access provenance over heap
bytes, not the budget arithmetic.

Evidence on ooRexx 5.3.0: run_tests.sh exit 0, 1646 PASS lines,
0 FAIL (v0.41: 1614). The other integration.json tests pass
unchanged (generated scan 175, AIX 338, format 200, union 660,
numeric 180, semantic 255; connector OpenSSL 27, native libc 14,
foreign libc 33). The public c-testsuite, 220 cases, run with
C_SUITE_WORKERS=2 on this machine: ISO flavour 203 agree, 15
refused, 2 timeout, 0 wrong (v0.41: 203/16/1); GNU flavour 209
agree, 9 refused, 2 timeout, 0 wrong (v0.41: 209/10/1). The
timeouts are 00040 and 00041: 00041 now completes in about 18s in a
single process but the harness allows 20s per case and the two
long cases run concurrently on 1.5 CPUs, so it still times out
there; the refusals are the same undefined behaviour correctly
refused as in v0.41. No customer C source was compiled.


## v0.43 — 8-queens performance

Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT. C v0.36: Claude
(Fable 5.2). C v0.37-v0.43: Muse. Muse writes this update.

00040 (8 queens) was profiled by scaling the board. At v0.42 the
5-queens form (1517684 steps, 830733 audit events, 51146 heap reads)
took about 23s with audit and 17.7s without, against 10.1s/7.6s for
the same program over a declared `int` array: the heap access path,
not the budget numbers and not journal appends (measured about
1.3us per packed event, linear), was the hot cause. Every `t[...]`
paid pointer shift and dereference object construction, three layout
computations, and per byte a tag table lookup, a bounds-checked cell
fetch, a general cell read, and number convert/mark/taint joins —
about 190us of extra work per heap int read over an array read.
A second cause was found in call-heavy recursion: the unsequenced
-effect check scanned every journal row in an operand range looking
for a write by the current frame, so `fib(n-1)+fib(n-2)` rescanned
both calls' journals at every `+` (fib(18): 104513 steps in 5.6s).

The fixes keep steps, audit rows, previous-writer links, results and
refusals identical — verified row-for-row against v0.42 on the
4-queens board (201303 steps, 111446 events, same selected rows and
field bytes) and pinned in `v043_test.rex` (37 checks):

- A plain little-endian heap `int` whose four bytes are untainted
  uchar cells with a compatible effective type records exactly the
  four byte READ/WRITE rows the general path records, in order, with
  the same writer links, tag and fragment state. Anything irregular
  (expired, unaligned, out of bounds, otherwise tagged, tainted,
  shadowed or uninitialized bytes) falls through to the general path
  before recording anything, so its partial rows and named fault are
  reproduced exactly. Whole-allocation heap view cells are reused
  after validation; subobject views are not cached.
- Index evaluation reads a whole-allocation heap int or a declared
  int array element directly, with the identical tick and operand
  order and no shift/dereference objects; everything else falls back
  with the already-evaluated base and index. Heap int `++`/`--` and
  compound assignment take the plain-int path, overflow included.
- The unsequenced-effect check no longer scans the operand range:
  the latest write by each frame depth is tracked as rows are
  recorded (a callee writes at a greater depth and cannot disturb
  its caller's entry), and that id lies in the range exactly when
  the frame wrote there. Conflicts are still refused
  `UB_UNSEQUENCED` with the same linked events.
- The audit offset index holds one entry per 256 events instead of
  one per event, with a sequential cursor for ascending scans;
  `auditRow` returns identical rows, including rows longer than its
  read window. Journal rows are appended as pieces, not built as
  intermediate strings.
- Layouts are cached per run and dialect; pointer, typed-integer,
  float, cursor, array and struct cell reads record directly with a
  summary cached against the exact value object; plain scalar expiry
  records its EXPIRE row directly; guest calls cache their tick kind
  and catalogue answer per name for the run, callee resolution is
  cached on the call node keyed by scope as variable cells are,
  statement line and block-scope need are cached on the statement,
  plain automatic scalar declarations define directly, and scope
  lookup/borrowed tables are created only when used.

Measured on this 1.5-CPU machine, interleaved against v0.42 under
the same load: 5-queens heap board about 24.9s to 11.4s (about
2.2x; about 23s to 10s unloaded), fib(18) 6.3s to 0.9s (about 7x),
00041 (primes to 5000) about 21.6s to 20.1s under load (about 19.5s
to 17.5s unloaded), and 00040 reaching its `LIMIT_AUDIT` refusal in
about 58.6s to 27.3s under load (47.3s to 23.4s unloaded). Step and
audit counts are unchanged in every case.

The default budgets are unchanged — 4000000 steps, 2000000 audit
events, 100000 cumulative cells, recipe and Bench caps as in v0.42 —
because raising them does not get 00040 to completion: it is
1043102 `chk` calls and 28831508 heap reads, an estimated 862
million steps and 462 million audit events by scaling the 5- and
6-queens counts, which at about 50 packed bytes per event is about
23GB of retained journal and, at the current heap-board rate, of
the order of an hour and a half of execution. Full per-access
provenance retention is the named remaining limit, not the budget
arithmetic; 00040 still refuses `LIMIT_AUDIT` by name, sooner, and
never silently truncates. In the external harness (20s per case,
two workers on 1.5 CPUs) 00040 and 00041 still time out there;
00041 completes alone returning 0.

Evidence on ooRexx 5.3.0: run_tests.sh exit 0, 1683 PASS lines,
0 FAIL (v0.42: 1646; `v043_test.rex` adds 37). The other
integration.json tests pass unchanged (generated scan 175, AIX 338,
format 200, union 660, numeric 180, semantic 255; connector OpenSSL
27, native libc 14, foreign libc 33). The public c-testsuite, 220
cases, run with C_SUITE_WORKERS=2 on this machine: ISO flavour 203
agree, 15 refused, 2 timeout, 0 wrong; GNU flavour 209 agree, 9
refused, 2 timeout, 0 wrong — the same counts as v0.42, the timeouts
being 00040 and 00041 under concurrency. No customer C source was
compiled.

## v0.44 — audit-journal compaction

Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT. C v0.36: Claude
(Fable 5.2). C v0.37-v0.44: Muse. Muse writes this update. Claimed on
lane rexxmas-c-cpp as REQ-00017153. v0.41, v0.42, v0.43 and sphere
v0.2 are published PASS on alchemy main.

The named remaining limit at v0.43 was full per-access provenance
retention: 00040 (8 queens) is an estimated 862 million steps and 462
million audit events, which at about 50 packed bytes per event is
about 23GB of retained journal. v0.44 compacts the journal encoding
transparently. A row is now a one-byte action code (lowercase when
before and after are the same string, stored once, which is every
READ; an action with no code carries its name as a string field), the
steps and line deltas from the previous row as zigzag varints,
address, owner, before and after as string fields, and the
previous-writer link as a zigzag delta from the row's own id, which
is implicit in its position. A string field is a varint: 0 is .nil, 1
is an inline length-prefixed literal, and n>=2 is dictionary entry
n-1. Address, owner and value strings repeat heavily (heap byte
labels, frame owners, small values), so one dictionary interns all of
them; it is bounded by `engine~auditDictLimit` entries (default 4096,
host-settable before the run, 0 for no interning) and strings beyond
the bound are stored inline, so the millions of per-invocation labels
in a long run cannot grow the dictionary without limit. The chunk
index still holds one entry per 256 events, now 28 bytes: journal
offset and the steps/line base the chunk's first delta applies to.
`auditRow` and `auditEvents` return the same nine-field rows as
v0.43, field for field and strict-equal, including .nil fields,
decimal-string id/steps/line/previous, previous-writer links, rows
longer than the read window, and chunk boundaries — verified
row-for-row against v0.43 on the 4-queens board (all 111446 rows) and
pinned in `v044_test.rex` (49 checks), including identical rows at
auditDictLimit 0, 1, 4 and 64, unknown actions, and non-canonical
previous links preserved exactly.

`engine~auditBytes` witnesses the retained size instead of asserting
it: journal bytes, chunk-index bytes, dictionary characters, and a
384-byte allowance per dictionary entry for the intern table, the
entry array and the string object beyond its characters (measured at
about 390 bytes of RSS per entry on this machine for short keys). It
does not count the materialised `auditEvents` cache, which exists
only when a caller asks for it, or mutable-buffer spare capacity.
The Bench API state reports `auditBytes` beside `auditCount`.

Measured on this machine, interleaved against v0.43 under the same
load. 4-queens (201303 steps, 111446 events, result 2): retained
journal 2126442 bytes, 19.1 per event, against 61.6 packed bytes per
event at v0.43; run about 1.55s against about 1.33s. 5-queens
(1517684 steps, 830733 events, result 10): 19154878 bytes, 23.1 per
event, against 64.6 packed; run about 16.5s against about 14.4s.
fib(20) (273638 steps, 98509 events), the hard case because almost
every label is per-invocation and the dictionary bound is reached:
4312840 bytes, 43.8 per event, against 65.2 packed; run about 2.45s
against about 2.0s. So the journal is roughly three times smaller on
the boards and a third smaller on fib, at roughly a sixth more run
time; that is the trade, stated plainly. The dictionary bound is the
knob: at 1024 fib retains 32.8 bytes per event and 5-queens 24.3, at
16384 fib retains 87.8 (the allowance dominates) and 5-queens 17.4
but runs slower; 4096 is the default because no measured case is
worse than the v0.43 packed form there.

The default budgets are unchanged — 4000000 steps, 2000000 audit
events, 100000 cumulative cells, recipe and Bench caps as in v0.43 —
and `LIMIT_AUDIT` still refuses by name at the event-count limit,
holding exactly auditLimit events, never truncating. Compaction does
not get 00040 to completion and no such claim is made: extrapolating
the 5-queens retained rate, its estimated 462 million events would
retain of the order of 10GB of journal (against about 23GB at the
v0.43 estimate), and its estimated 862 million steps are still of
the order of hours of execution at the measured board rate. Steps
and time, not journal bytes alone, block completion; full per-access
provenance retention remains the named limit, now about three times
cheaper per event. At the default auditLimit the retained journal is
of the order of 44MB instead of about 123MB packed.

Evidence on ooRexx 5.3.0: run_tests.sh exit 0, 1732 PASS lines,
0 FAIL (v0.43 recorded 1683; `v044_test.rex` adds 49 checks). The
other integration.json tests pass unchanged (generated scan 175, AIX
338, format 200, union 660, numeric 180, semantic 255; connector
OpenSSL 27, native libc 14, foreign libc 33). The public c-testsuite,
220 cases, run with C_SUITE_WORKERS=2 on this machine: ISO flavour
203 agree, 15 refused, 2 timeout, 0 wrong, as at v0.43; GNU flavour
208 agree, 9 refused, 3 timeout, 0 wrong in two runs. The third GNU
timeout is 00204 (long double), which completes alone returning 0 in
about 16.6s against about 12.2s at v0.43 and now crosses the 20s
harness limit under concurrency; 00040 and 00041 time out as before.
No customer C source was compiled.

## v0.45 — missing-library batch

Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT, v0.36 Claude
(Fable 5.2). C v0.37-v0.45: Muse. Muse writes this update.

The modelled library catalogue is now served in full, in one place
(`catalogueNames`), with a guest definition always winning over the
catalogue and a guest prototype linking to it. POSIX/GNU names
(`gnuLibraryNames`: `strnlen`, `strdup` family extras, `getline`,
`asprintf`, `setenv`, `random`, the `_r` time forms, `dprintf`, ...)
are served only in the named GNU flavour (extension
`posix-library`, with `_GNU_SOURCE` predefined); the ISO flavour
refuses them by name (`DIALECT:`).

* Math: the whole `<math.h>` catalogue in double, float and long
  double form — rounding (`nearbyint`, `rint`, `lrint`, `llround`,
  ...), `pow`, `atan2`, `hypot`, `fmod`, `remainder`, `fdim`,
  `fmax`/`fmin`, `copysign`, `nextafter`, `scalbn`/`scalbln`/`ldexp`,
  `frexp`, `modf`, `ilogb`, `logb`, the inverse and hyperbolic
  families, `exp2`/`expm1`/`log2`/`log10`/`log1p`, `cbrt`.
  Rational results are exact; transcendentals are decimal series at
  140 digits rounded once to the target format. Classification
  (`signbit`, `isnan`, `isinf`, `isfinite`, `isnormal`, `fpclassify`)
  is served type-generically. Nonfinite values are not modelled
  anywhere in this engine, so `INFINITY`, `NAN` and `HUGE_VAL` are
  not defined and a domain error, pole or overflow refuses by name
  (`FLOAT_DOMAIN:` / `FLOAT_RANGE:`) instead of inventing a NaN.
* String/memory: `memchr`, `strncat`, `strpbrk`, `strtok`,
  `strcoll`, `strxfrm`, `strerror`, plus the GNU forms above.
  `div`/`ldiv`/`lldiv`/`imaxdiv`, `imaxabs`, `strtoimax`/`strtoumax`.
* `rand`/`srand` (and GNU `random`/`srandom`) are the glibc TYPE_3
  generator, deterministic per run, default seed 1; the environment
  starts empty (`getenv` returns NULL until GNU `setenv`).
* `exit` runs `atexit` handlers LIFO and keeps its status, including
  when `main` simply returns; `quick_exit` runs only
  `at_quick_exit` handlers; `_Exit` runs none. `abort` refuses by
  name (`ABORT:`) after any SIGABRT handler. `aligned_alloc`, GNU
  `posix_memalign` and `reallocarray` (overflow returns NULL).
* Multibyte and wide: `mblen`/`mbtowc`/`wctomb`, `mbstowcs`/
  `wcstombs`, the restartable forms, `btowc`/`wctob`, the
  `char16_t`/`char32_t` conversions, the `wcs*`/`wmem*` families,
  `wcsto*` numeric conversions with end pointers, `isw*`/`tow*`,
  and wide stream I/O. The C locale is the only locale: a byte is
  its own wide character, collation is byte order, `setlocale`
  accepts only `"C"`/`"POSIX"`/`""` (anything else returns NULL),
  and values outside 0..255 fail with `EILSEQ` where C specifies it.
* `signal`/`raise` with persistent handlers and `SIG_IGN`; a
  default action terminates by named refusal (`SIGNAL:`).
  `<fenv.h>` exception flags are modelled; directed rounding is
  not, so `fesetround` to a nonzero mode fails rather than
  pretending. Math domain errors refuse instead of setting flags.
* `stderr` is a real stream (`engine~errorOutput`), `perror` writes
  there, and `ungetc`/`ungetwc` pushback is visible to `getchar`,
  `fgets`, `scanf`, `getline` and virtual files alike, with
  `ftell`/`fgetpos` reporting the logical position. `fputc`,
  `fputs`, `setvbuf`/`setbuf`, `fgetpos`/`fsetpos`, `remove`,
  `rename` and `tmpfile` work over the virtual files; removing an
  open file unlinks the name and keeps the handle's bytes.
* Formatted I/O: `fscanf`, the `v*printf`/`v*scanf` forms through a
  guest `va_list`, `swprintf`/`vswprintf`, `%ls`/`%lc`, GNU
  `asprintf`/`vasprintf`/`dprintf` (descriptors 1 and 2 only).
  `%p` refuses by name: pointer addresses are not modelled.
* Headers gained the missing types and macros only, as before:
  `assert.h` (with `NDEBUG` honoured per inclusion; a failed
  assertion refuses as `ASSERT:` with the expression text and line,
  `__FILE__` is not modelled), `iso646.h`, `stdnoreturn.h`,
  `inttypes.h` (`PRI*`/`SCN*`, `imaxdiv_t`), `locale.h` (`lconv`),
  `signal.h`, `fenv.h`, `uchar.h`, `wchar.h`/`wctype.h`,
  `timespec`/`TIME_UTC`, the full `errno` macro set, `div_t`
  family, `max_align_t` (withheld on the AIX flavour, where
  floating aggregate layout is not qualified, rather than refusing
  every `<stddef.h>` inclusion), `ssize_t`, `EXIT_*`, `RAND_MAX`,
  `BUFSIZ` and friends. `timespec_get` and GNU
  `clock_gettime`/`clock_getres` follow the deterministic clock
  (whole seconds, `tv_nsec` 0; resolution reported as one second).
  `localtime` and its `_r` form remain UTC: the host timezone is
  never consulted.

`v045_test.rex` pins the batch (75 checks). Limits, stated plainly:
no nonfinite values, no locale but C, no directed rounding, no
`tmpnam`/`gets` (refused by policy as before), signal default
actions and `abort` terminate by named refusal rather than a host
signal, and the usual string/copy/line budgets refuse by name.

## v0.45 — performance

Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT. C v0.36: Claude
(Fable 5.2). C v0.37-v0.45: Muse. Muse writes this update.

Performance only; no language, budget or journal-format change.
Steps, audit rows, retained journal bytes, results and named
refusals are identical to v0.44, pinned in `v045_perf_test.rex`
(30 checks), which also passes unchanged against the v0.44 engine.

The long-double hot cause was not the arithmetic: `CFloat` set
`numeric digits 12000` unconditionally, so every division computed
thousands of digits (measured about 0.8ms for one 20-digit division
at 12000 digits, against about 2us at the digits the operands
need), and `%e`/`%g` additionally binary-searched the decimal
exponent multiplying by `10**5000`-sized powers. Exact integer
arithmetic now runs at digits derived from the operands and
exponent actually present — a value near 1 needs about twenty
digits, an extreme long double about five thousand — integer
division replaces `trunc(a/b)`, and the decimal exponent is read
from the ratio's digit lengths with a left-aligned digit-string
comparison. Rounding is the same exact rational rounding,
including subnormal and near-maximum long doubles and
`%.21Le` of `1e4932L`, all pinned.

Around it, paths that record identical rows: bitwise operations
on the eight-byte forms with the string bit functions instead of
one loop iteration per bit; a typed integer/float or exact-view
pointer assignment recording its WRITE row directly instead of
through the general recorder; declared-array pointer arithmetic,
index, dereference and NUL-terminated string reads taking the
cell shift/deref returns, with anything irregular falling back
before recording anything; struct member cells in field order
for copies; a second journal value-cache entry and an address
cache (dictionary insertion order, and therefore retained bytes,
unchanged); and smaller statement reductions in binary dispatch,
the unsequenced-effect guard and statement-scope tracking.

Measured on this 1.5-CPU machine, interleaved against v0.44 under
the same load, two rounds alternating order, averages quoted. A
2000-iteration long-double loop (34019 steps, 18008 events): about
5.3s to about 0.76s (about 7x). c-testsuite 00204 alone (160486
steps, 128773 events, result 0, output unchanged): about 9.7s to
about 7.2s (about 1.34x). A 20000-iteration 64-bit bitwise loop:
about 19.3s to about 7.2s (about 2.7x). The integer boards move
less: 4-queens about 1.99s to about 1.80s, fib(20) about 2.92s to
about 2.92s, primes to 2000 about 6.71s to about 5.40s, all with
identical steps, audit counts and retained bytes; the v0.44
journal-compaction cost on those cases is therefore not claimed
recovered in full. The default budgets are unchanged — 4000000 steps, 2000000 audit events, 100000
cumulative cells, dictionary bound 4096 — and 00040 still refuses
`LIMIT_AUDIT` by name; no completion claim is made.

Evidence on ooRexx 5.3.0, merged library+performance tree:
run_tests.sh exit 0, 1839 PASS lines, 0 FAIL (v0.44 recorded 1732;
`v045_test.rex` adds 75 library checks, `v045_perf_test.rex` 30).
Public c-testsuite, 220 cases, C_SUITE_WORKERS=2: ISO 203 agree,
15 refused, 2 timeout, 0 wrong; GNU 209 agree, 9 refused,
2 timeout, 0 wrong (00204 now completes in the harness; 00040 and
00041 still time out under concurrency). Generated/connector
integration tests were not rerun for v0.45. No customer C source
was compiled.
