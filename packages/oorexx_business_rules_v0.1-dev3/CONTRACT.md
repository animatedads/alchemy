# Language plugin contract — candidate 1

Architecture: Tom Dyer. Implementation: ChatGPT.

The core never interprets rule text. Language engines are independently replaceable, with shared native objects at the boundary. A language plugin must support authoring and execution through the same grammar and semantics. No UI-specific dependencies.

## Implemented callable contract

| Method | Arguments | Result |
|---|---|---|
| language | none | language identifier |
| version | none | language specification version |
| describe | none | Directory: LANGUAGE, VERSION, GRAMMAR, KEYWORDS, CAPABILITIES |
| validate | source, bindings | RuleDiagnostic: status, code, start, length, expected, tokens |
| complete | source, cursor, bindings | Directory: START, LENGTH, ITEMS; .nil for invalid cursor |
| graph | successful validation | Directory: NODES, EDGES; .nil for invalid input |
| evaluate | rule, validation, objects, bindings | RuleResult: status, value, trace, ruleId, revision, language |

Validation statuses: VALID, INCOMPLETE, INVALID. Execution statuses: OK, UNKNOWN, INVALID, ERROR. All comparisons in numeric reference grammar are case-sensitive tokens; paths are exact declared keys. Numeric literals use ooRexx DATATYPE('N'). Decision tokens start A-Z and contain A-Z, 0-9, underscore. Whitespace: spaces, tabs, CR, LF. Source offsets are one-based ooRexx string positions, with length in the same units. UI adapters must translate Qt6/WASM cursor units (including Unicode offsets) rather than assume equivalence. Reference language uses ASCII keywords. Completion returns replacement span for the whole current token, and candidates filtered by prefix. `<number>` and `<decision>` are placeholders, not executable insertions. Prefix completion is not a claim the remaining suffix is valid: revalidate the edited full source. Validation is the authority before execution.

Graph nodes are arrays [id,label]; edges [sourceId,targetId,relationship]. Successful runtime trace contains ordered graph node IDs. Error/unknown trace currently carries reason/path strings instead; a future typed event format must distinguish these. IDs local to a particular graph; not durable across revisions. No business object data in successful trace; source paths and rule IDs can themselves be sensitive metadata.

RuleBindings maps a vocabulary path to [object directory key, approved getter method, kind]. Caller owns declaration and object authority. RuleBindings does not establish getter purity or plugin isolation. Bindings and validation objects are trusted caller-side data. Core validates before evaluate; direct plugin calls must supply the validated definition and matching bindings. Do not treat this API as a security boundary.

RuleMonitor(capacity) optionally attaches to engine; snapshot returns EVENTS and DROPPED, newest retained events in FIFO order. Events contain RULE, REVISION, LANGUAGE, STATUS, TRACE. No timestamps, durations or global counters yet. Capacity must be positive. Monitor snapshots copy event directories and traces. Prototype assumes trusted callers and no changes to rules or binding declarations during evaluation.

## Required evolution for ooDialog Designer, testing and monitoring

These are next-stage contracts, NOT implemented in dev1:

- Versioned machine-readable grammar or token schema, lexical highlighting ranges, structured completion candidates with insertion text, kind, documentation, replacement span and availability; dynamic object/schema vocabulary and type filtering. Incremental parse and recovery, multiple diagnostics with severity, source ranges, quick fixes. Separate language version from plugin implementation and contract versions.
- Syntax, binding, type, semantic, cross-rule and policy/authority validation with explicit evidence and unresolved/unsupported outcomes. Compliance against an identified external policy/rule set is a separate operation from language conformance. Never imply a successful parse establishes legal compliance.
- Rule dependencies, source-mapped graph nodes/edges, rule and object requirements, provenance, exception and conflict relations, graph capabilities and bounded graph expansion. Native language AST remains private/opaque unless explicitly exposed by its plugin.
- Headless test suites (inputs, expected native results and statuses, expected trace, negative/boundary tests, coverage, fixtures and replay), reproducible snapshots and version binding. No mutation of live objects during an editor test; explicitly isolated test contexts for action-capable engines.
- Runtime events: correlation/evaluation IDs, revision and plugin implementation version, start/end, elapsed time from estate time service where appropriate, status, structured trace, coverage, errors and bounded/redacted evidence. Separate monitoring transport from evaluation. Integrate existing estate instrumentation and graph/UI facilities rather than create rivals. Optional estate adapters; no mandatory estate dependency for native core.
- Editor consumer: language picker, validation markers, caret completion, navigation, semantic graph, test-run panel, result and monitoring views. Must use existing ooDialog Designer and graph infrastructure, never duplicate parser in UI. Publication gates and review workflow distinct from editing drafts.

## Qualification sequence

1. Native tests using provided interpreter (dev1 passed 49 assertions).
2. Establish existing estate object examination, instrumentation, graph, rule/policy, Designer and package conventions; bind optional adapters.
3. Add meaningful independent standard-language implementation with a declared conformance profile and tests. A second toy plugin is not standard conformance.
4. Qualify editor-facing contract with Qt6 and WASM Designer; qualify distributed execution and monitoring on estate emulator. No claim these gates passed in dev1.

## Dev2 additive extension

FEEL profile plugin adds `lex(source)` -> array of `[kind,text,start,length]`, offsets one-based in ooRexx string units; kinds WORD, STRING, OPERATOR, BAD_STRING, OPEN_STRING. WORD includes keywords, identifiers and decimal tokens; contextual classification remains a later refinement. `complete` adds CANDIDATES, each a directory of LABEL, INSERT, KIND. Placeholder INSERT is .nil. `graph` adds SPANS directory keyed by uppercase graph-node identifiers with `[start,length]`. These fields are optional capability-gated additions, not assumed available on every dev1 plugin. Adjacent token boundaries prefer the token beginning at the caret. Completion is prefix-based and the full source must be revalidated. `describe` separates IMPLEMENTATION and CONTRACT from language profile VERSION. Full FEEL conformance is not asserted.

`RuleTestCase~new(name,ruleId,fixture,expectedStatus,expectedValue=.nil)`; `fixture~makeObjects` supplies fresh native objects; `RuleTestSuite~add(case)` and `~run(engine,bindings)` produce PASSED, FAILED and CASES. Each case includes NAME, RULE, EXPECTED_STATUS, EXPECTED_VALUE, ACTUAL_STATUS, ACTUAL_VALUE, TRACE, PASS, and REVISION if evaluation returned a result. TEST_ERROR for fixture/evaluation condition; NO_RULE for absent rule. Strict scalar comparison, not structural equality. The runner is not an isolation boundary or revision-pinned replay mechanism. No UI, external policy compliance, or distributed qualification is implied.

## Dev3 additive expression profile

`FEEL/1.5-profile2` advertises TYPED_AST. The expression plugin returns a validation subtype containing `root` for plugin-side inspection; consumers should prefer the public graph, token and span interface rather than couple to internal node classes. AST node IDs are deterministic for identical source/profile, local to the parse, not stable across edits. `graph` supplies NODES, EDGES, SPANS; node labels include rule source, so treat them as potentially sensitive. Nodes correspond to operands, operators, grouping, function calls and conditionals. Conditional edge labels are condition/true/false, other edges are one-based operand positions. Trace is visited IDs in evaluation order, including a visited node that fails or returns UNKNOWN. No observed object values are written to the trace. An execution result may be a `FeelTypedResult` exposing `valueKind` (NUMBER/STRING/BOOLEAN); on non-OK outcomes this is the expected static type, not the type of the .nil value. Legacy results are unchanged.

Completion retains one-based replacement ranges and structured CANDIDATES. It filters candidates using speculative prefix validation, with representative literals for placeholders. It is not exhaustive type-directed completion: e.g. function names may be offered before their argument/return constraints are resolved, and the existing suffix may invalidate a suggestion. Full validation remains authoritative. Static type checking prohibits mixed arithmetic, mismatched comparison operands and differing conditional branch types. The profile uses left-to-right short circuit and UNKNOWN propagation rather than full FEEL null rules. Input limits: 8192 source units, 256 tokens, 32 nesting levels. No evaluator resource isolation is implied. Regression count 131. No UI, Datalog, compliance or estate qualification claimed.
