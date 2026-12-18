# Language plugin contract — candidate 1 (through dev10)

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

## Dev4 additive inference profile

`DATALOG/positive-1` advertises INFERENCE, PROOF_GRAPH, SOURCE_TOKENS and STRUCTURED_COMPLETION. Public `lex(source)` returns `[kind,text,start,length]` for KEYWORD, INTEGER, VARIABLE, IDENTIFIER (lexical categories, not proof of semantic validity). Internal validation token representation is plugin-specific; clients use lex. `complete` returns START, LENGTH, ITEMS and CANDIDATES with LABEL, INSERT and KIND (TOKEN or PLACEHOLDER, whose INSERT is .nil). Prefix completion is not exhaustive or suffix-aware. Predicate vocabulary includes previously parsed predicate names and external binding names. Static graph NODES/EDGES/SPANS identify clauses and query; clause IDs `cN` are local to definition, `query` identifies the final query. Dependency edges can be cyclic. Successful trace is the ordered set of clauses which produced at least one unique fact, followed by query, not an event per rule firing. `DatalogResult~valueKind` is RELATION; `value` is an array of binding directories with exact lexical scalar values. A successful ground query returns an array containing one empty directory; no match returns an empty array. Missing external values and resource limit errors remain distinguishable from no match.

`DatalogResult~proof` is a separate graph directory: NODES are `[factId,canonicalFactLabel,producingClauseId]`, EDGES are `[premiseFactId,derivedFactId,producingClauseId]`, ANSWERS is an array of fact IDs aligned with the returned binding rows on successful completion. IDs `fN` are evaluation-local; the producingClauseId maps to static graph SPANS. The graph records first-discovered derivations, not every possible proof. Proof labels contain observed fact data and must not be implicitly exported or placed in shared monitoring. On errors proof may be partial, ANSWERS may be absent; result status is authoritative. Budget exhaustion returns ERROR with no result, trace INFERENCE_LIMIT. Monitor remains the common bounded in-process monitor and does not automatically record proof graphs.

External facts are a restricted plugin extension, `external predicate.` resolving the predicate name via an approved numeric RuleBindings getter. The getter must return an unsigned integer string; missing values produce UNKNOWN, incompatible values ERROR. This is not a general object-to-relation binding or an isolation boundary. Validation enforces positive range-restricted clauses, consistent arity, declared external binding and single final query. Semantic diagnostic spans may cover the full source. No negation, aggregation, arithmetic, quoted terms, anonymous variables or cross-library inference. Limits are documented in README.

`RuleTestCase~new(name,ruleId,fixture,expectedStatus,expectedValue=.nil,comparator=.nil)` adds optional trusted comparator with `matches(expected,actual)` returning Boolean. Only invoked when status matches. Default remains strict scalar comparison. `.DatalogAnswerComparator` checks unordered arrays of binding directories, with exact scalar values and row multiplicity. Comparator failures are TEST_ERROR. No fixture isolation or deep generic object comparison implied.

## Dev5 additive object projection interface

`RuleBindings~declarePath(path,root,chain,kind)` returns Boolean. `chain` is a dense array of 0–16 approved zero-argument getter names (ASCII letters/digits/underscore, nonempty); kind currently NUMBER. Empty chain means the named root. `binding(path)` retains the existing three fields, with field 2 an array of method names for nested paths and a string for legacy `declare`; copied on return. Legacy `declare` now rejects names outside that same lexical method-name profile. `paths` remains the scalar vocabulary. Missing intermediate/leaf `.nil` maps to UNKNOWN/NIL_VALUE; missing methods or conditions map to ERROR. Explicit caller declarations determine access, not arbitrary rule-authored method names. Trusted getter side effects are not prevented.

`RuleBindings~declareRelation(name,root,collectionChain,columns)` registers a separately named relation. `collectionChain` leads from the root to a dense one-dimensional `.Array`; `columns` is a dense array of 1–16 getter-chain arrays relative to each member. Registration copies all arrays and rejects duplicate names across both binding namespaces. `relationNames` returns a sorted array, `relationArity(name)` returns the column count or 0 for an absent relation, and `examineRelation(name,objects)` returns `[status,payload]` where OK payload is a dense array of scalar row arrays. No reference identity or implicit traversal is exposed. Maximum 2048 rows; each chain has at most 16 getters. Unknown/missing input differs from successful empty collection. Getter failures, wrong types and exceeded limits report ERROR. Caller owns lifecycle, stable business identifiers, approved getter semantics and coherent snapshots.

`DATALOG/positive-2` (`.DatalogRelationPlugin`) adds NATIVE_RELATIONS to describe capabilities. Same `external name.` extension, with arity derived from the declared relation; scalar external inputs retain unsigned-integer restriction. Relations accept exact lexical constants in the profile domain. Entire relation validated before insertion; duplicate rows become one fact. Proof nodes link to the external clause, not individual object reference identities or every duplicate source row. Relation names are available to completion and arities to validation. `positive-1` remains registered separately and rejects relation-only bindings. No global engine changes to dispatch or result shape. This is not full standard Datalog or arbitrary collection support. New tests cover native cyclic relationships, nested scalar paths, aliasing of declaration arrays, profile compatibility, empty/missing/invalid inputs, limits and getter failures. 223 native assertions in six suites.

## Dev6 additive class applicability and library exploration

No changes to the seven required language plugin messages. The following are core
library/engine messages, not new obligations for language implementations.

| Receiver/message | Arguments | Return |
|---|---|---|
| RuleLibrary.ruleIds | none | sorted rule ID array |
| RuleLibrary.associate | ownerClass, slot, ruleId, allowOverride=.false, overrides=.false | Boolean registration result |
| RuleLibrary.associations | none | copied array of `[Class, slot, ruleId, allowOverride, overrides]` |
| RuleLibrary.resolveClass | actual Class | RuleClassResolution or .nil for invalid input |
| RuleLibrary.resolveObject | actual object | same; .nil for .nil subject |
| BusinessRulesEngine.resolveApplicable | object | same as library resolveObject |
| BusinessRulesEngine.evaluateApplicable | object, roots, bindings | Directory: STATUS, RESOLUTION, RESULTS |
| RuleLibrary.addToGroup | path, ruleId | Boolean registration result |
| RuleLibrary.groupPaths | none | sorted explicit membership paths |
| RuleLibrary.groupRules | path | sorted rule IDs, empty if absent |
| RuleLibrary.groupGraph | none | Directory: NODES, EDGES |
| RuleClassResolution.target/status | none | actual Class / OK or CONFLICT |
| RuleClassResolution.slotNames | none | sorted applicable slot keys |
| RuleClassResolution.slot | key | copied Directory: CODE, SELECTED, CANDIDATES; .nil if absent |
| RuleClassResolution.effectiveIds | none | deduplicated selected rule IDs, empty on conflict |
| RuleClassResolution.classGraph | none | RuleClassGraph |
| RuleClassGraph.new | Class | class hierarchy graph |
| RuleClassGraph.nodes / edges | none | array of Class references / array of `[childClass,parentClass,INHERITS]` |

Class association registration requires an existing rule and one association per
exact Class/slot. Registration records intent, not successful validation for every
possible descendant. A slot report CODE is OK, PROTECTED_RULE,
OVERRIDE_NOT_DECLARED or AMBIGUOUS_INHERITANCE (priority in that order for failures).
SELECTED is the rule ID or .nil. CANDIDATES is an array of directories with OWNER
(actual Class), RULE, ALLOW_OVERRIDE, DECLARES_OVERRIDE, STATE (LOCAL, INHERITED,
OVERRIDDEN or CONFLICT). For an unrelated conflict, independently resolved slots
can still have SELECTED for inspection, but effectiveIds is empty and no execution
occurs. Class comparisons use native Class references and isSubclassOf, including
mixin parents; same-named independent classes are distinct. All applicable
ancestor/descendant pairs must permit/declare override, not only the final winner.
Multiple incomparable maximal declarations cause conflict. Group path and slot
keys are case-sensitive; group paths have nonempty slash-separated segments. Same
rule can be a member of several groups; graph NODES rows `[id,kind,label]`, EDGES
`[from,to,CONTAINS|MEMBER]`; IDs prefixed GROUP: or RULE:. Class graph uses native
references rather than string IDs and snapshots of structural arrays. No persistent
class identity mapping or automatic scan of all subclasses in the estate.

Evaluation supplies actual subject under THIS in a shallow copy of roots. Existing
THIS with another object yields ROOT_CONFLICT. ERROR for nil subject. CONFLICT for
any invalid applicability slot. OK means all selected individual statuses are OK
(or no applicable rules); RULE_FAILURE means at least one non-OK individual result.
All selected IDs are evaluated once, in sorted slot order, with individual results
and existing monitoring. No dependency scheduling or transactional guarantee. A
rule returning OK with value false remains OK; normative interpretation belongs
to the rule/plugin and application. Direct evaluate is unchanged and bypasses
class applicability. Class associations, protection flags and getters are trusted
application metadata; no Security Manager integration or compliance certification.

Native Rule specialisations: DecisionRule, EligibilityRule and PricingRule (the
latter two subclass DecisionRule), ConstraintRule, InferenceRule, ObligationRule,
ProhibitionRule. They inherit the existing constructor. No extra behavior is
implied by the semantic class name. Application-specific subclasses are supported.
The editor should present class applicability, rule-class taxonomy, and grouping
as independent views, using resolution evidence rather than imposing a second
inheritance algorithm. 297 native assertions across seven suites; actual UI,
distributed execution and Autobuild acceptance not qualified in this package.


## dev7 dependency authoring and evaluation contract

All methods below use native objects and require no language plugin changes. Existing rule constructors and single-rule evaluation remain compatible.

| Owner | Method | Arguments / returns |
|---|---|---|
| RuleLibrary | dependsOn | consumer ID, prerequisite ID; Boolean; existing rule IDs only, no self-edge or duplicate |
| RuleLibrary | removeDependency | consumer ID, prerequisite ID; Boolean; false if absent |
| RuleLibrary | prerequisites | ID; sorted defensive Array of direct prerequisite IDs |
| RuleLibrary | dependencyPlan | dense 1-D Array of target IDs; RuleDependencyPlan |
| RuleLibrary | dependencyGraph | no arguments; graph over all rules |
| RuleDependencyPlan | status | OK, CYCLE, UNKNOWN_RULE or INVALID_TARGETS |
| RuleDependencyPlan | order | defensive Array of rule IDs; empty on invalid plan |
| RuleDependencyPlan | prerequisites | ID; defensive Array of direct prerequisite IDs as captured in the plan |
| RuleDependencyPlan | residual | IDs remaining after topological sort stalls; includes downstream dependents, not necessarily exact cycle membership |
| RuleDependencyPlan | missing | unknown target/prerequisite IDs |
| RuleDependencyPlan | graph | Directory NODES (id, RULE, label), EDGES (prerequisite ID, consumer ID, REQUIRES); invalid/cyclic plans remain inspectable |
| BusinessRulesEngine | evaluatePlan | targets, objects Directory, bindings; report Directory |

Plans capture a requested transitive dependency closure; duplicate targets and shared prerequisites execute once. Kahn ordering chooses the lexically smallest ready ID. Cyclic edges are permitted as editor draft data but the cycle prevents plan execution. Unrelated cycles outside the requested closure do not prevent execution. Graph nodes use library rule IDs, not language graph IDs; UI should qualify local language graph node IDs by rule ID and revision. The plan graph is a structural snapshot, not an atomic snapshot of rules, objects, or bindings.

Report keys: PLAN (RuleDependencyPlan), STATUS, RESULTS (Directory indexed by rule ID), ORDER (Array of actual processing order, including blocked outcomes), DIAGNOSTICS (Directory mapping rule IDs to validation codes). Plan-level status also includes INVALID_ROOTS, ROOT_CONFLICT, INVALID_PLAN and RULE_FAILURE. A graph error or failed validation of any rule in the requested closure prevents all evaluation. Plugin registration and syntax/binding validation are checked before invoking evaluate; normal single-rule evaluation revalidates. Plugin validation is trusted to be side-effect free. Caller-supplied roots beginning `RULE:` (case-insensitive check) are rejected. A consumer gets a shallow copy of caller roots, with direct successful prerequisites added under exact `RULE:<id>` keys. No transitive prerequisite is exposed unless explicitly declared as direct. Use approved `declare`/`declarePath` bindings to examine `RuleResult~value`, `~valueKind` where supported, and compatible result structures. The dev7 scalar examination contract still only accepts numeric data; rich generic cross-language object projections remain future work. Runtime read of an undeclared or unavailable prerequisite root produces the existing missing-root behavior; no per-rule static binding dependency analysis is implemented.

If a prerequisite's status is not OK, the consumer receives a synthetic RuleResult with status BLOCKED, .nil value and direct blocking IDs in trace. Blocked outcomes are recorded by RuleMonitor. Independent branches continue; aggregate status RULE_FAILURE if any node is non-OK. A successful false/reject decision is not an engine failure. The result values are actual native objects, not deep copies; plugins and callers must respect the trusted read-only contract.

`evaluateApplicable` retains its previous behavior when there are no dependency declarations on effective rules. Otherwise it plans all selected effective IDs, rejects class-associated prerequisite IDs not in the effective set (CLASS_RULE_NOT_EFFECTIVE; BLOCKED_RULE contains the first offending ID), and allows unassociated helper IDs. Class reports retain RESULTS as an Array of effective selected results in the original selection order, plus PLAN and (when execution attempted) PLAN_REPORT with the complete dependency report. Class conflict still prevents all execution. Explicit `evaluate` and `evaluatePlan` are not class applicability enforcement APIs; they do not grant authority. No Security Manager integration or isolation. Concurrent modifications are unsupported; the engine does not implement locking, rollback or transactional evaluation.

Qualification: `test_dependencies.rex` covers cross-language FEEL/Datalog handoff, numeric and relational values, ordering, duplicate targets, graph snapshots, bad definitions, unknown plugins, failed prerequisites, independent branches, monitor events, cycle repair and class override protection. 80 new checks; 377 total across eight native suites. UI and estate qualification are outstanding.

## dev8 — Normative snapshot profile

Language `NORMATIVE`, version `snapshot-1`, plugin `.NormativeRulePlugin` in
`normative_rules.cls`. This is an explicitly local profile, not a claimed
implementation of SBVR, RuleSpeak or LegalRuleML.

```
oblige ACTION from YYYYMMDD until YYYYMMDD asof PATH when CONDITION unless EXCEPTION by YYYYMMDD observed PATH
prohibit ACTION from YYYYMMDD until YYYYMMDD asof PATH when CONDITION unless EXCEPTION observed PATH
permit ACTION from YYYYMMDD until YYYYMMDD asof PATH when CONDITION unless EXCEPTION
```

ACTION is a single non-reserved identifier, not a method name to dispatch.
CONDITION is a declared numeric binding returning exactly `0` or `1`, or
`always`; EXCEPTION is a declared numeric binding returning exactly `0` or `1`,
or `never`. As-of and observation paths use existing approved getter bindings.
As-of is a valid Gregorian calendar date. Observation is a valid date not later
than as-of, or exactly `0` for explicitly known non-performance. Missing data
is UNKNOWN, not zero. An invalid date or flag is ERROR. Dates are eight-digit
strings in the existing numeric binding profile, not localised display strings.
The effective interval and deadline are inclusive; an obligation's deadline
must fall inside its effective interval. Pre-window observations do not count.
No current system clock is consulted. Applications must supply consistent
historical facts for the as-of date.

### Finding semantics

The native `.NormativeFinding` (read-only attributes `modality`, `action`,
`state`, `asOf`, `effectiveFrom`, `effectiveUntil`, `due`, `observed`,
`applicable`, `violation`) is the value of a successful `.NormativeResult`,
a subclass of `.RuleResult`. Nonapplicable, excused and inactive findings set
applicable to 0; a violation sets violation to 1. Both getters expose numeric
flags for use by another language. Unread optional due/observed are `.nil`.

| State | Interpretation |
|---|---|
| INACTIVE | As-of outside effective interval; later getters not read. |
| NOT_APPLICABLE | Condition false; exception and observation not read. |
| EXCUSED | Exception true; observation not read. |
| PERMITTED | Applicable permission; no action invoked. |
| PROHIBITED | Applicable prohibition with no recorded in-window performance. |
| PENDING | Applicable obligation, no qualifying performance, as-of <= deadline. |
| FULFILLED | Applicable obligation, observed qualifying performance <= deadline. |
| VIOLATED | Prohibited action observed, or obligation overdue or performed late. |

All eight states have execution status OK; violation is not execution failure.
UNKNOWN/ERROR have no finding. Existing plan failure propagation therefore
allows consumers of violations while blocking consumers of unknown evidence.
Permissions are normative findings, not Security Manager grants. Prohibitions
are not enforcement. No action dispatch occurs.

### Editor, graph and monitor

`describe`, `lex`, `validate`, `complete`, `graph`, and `evaluate` use the
existing contract. Source positions are one-based; the profile returns
placeholder candidates `<action>` and `<date>` without insertion text, and
contextual keywords and declared paths. Validation rejects reversed intervals,
out-of-window deadlines, invalid calendar dates and undeclared paths. Candidate
completion is prefix-based, not exhaustive suffix-aware repair; validation
remains authoritative. Static graph IDs ASOF, WINDOW, CONDITION, EXCEPTION,
DEADLINE (obligation only), OBSERVED (obligation/prohibition), OUTCOME map to
source spans. Trace records consulted nodes, then OUTCOME on success; failures
append the diagnostic code. Graph CONTINUE and STOP edges describe potential
paths, not actual outcome values. Monitor events optionally include a copied
`FINDING` directory (`MODALITY`, `ACTION`, `STATE`, `ASOF`, `DUE`, `VIOLATION`).
`RuleMonitor` accepts an optional trusted `monitorSummary` result method, copies
only scalar String or nil values, and copies the summary again on snapshot.
Ordinary result events are unchanged. This is a local trusted hook, not a
redaction or authorisation boundary; do not expose summaries indiscriminately.

### Boundaries

Single-rule, stateless, single observation snapshot semantics only. No persisted
obligation instances, continuing obligations after expiry, event history, multiple
observations, contrary-to-duty reasoning, inter-rule normative priority or legal
compliance certification. An as-of after the window returns INACTIVE, not a
retrospective compliance assessment; use an in-window historical snapshot or a
future lifecycle implementation. Conditions/exceptions are evaluated from
caller-supplied facts at as-of, not automatically from facts at action time.
Do not infer compliance from missing data or a negative finding flag alone.

## dev9: persistent obligation instances and normative conflict reports

`::requires 'obligation_ledger.cls'` adds independent native ooRexx objects; no
change to existing plugins or their grammar. The ledger is explicitly driven by
an application, not by an implicit engine action. Caller supplies a stable,
unique obligation occurrence ID and subject ID (exact, case-sensitive strings,
1–256 bytes). The subject must identify the same business occurrence throughout.

### ObligationLedger

| Message | Contract |
|---|---|
| `issue(id, subject, outcome)` | Accept an OK `.NormativeResult` with an `oblige`/`PENDING` finding. Capture rule ID/revision, action, issue date and deadline. No issuance from permission, prohibition, unknown, already fulfilled or violated findings. |
| `advance(id, asOf)` | Record explicit nondecreasing calendar evaluation date (YYYYMMDD), independently of current rule library. |
| `observe(id, asOf, performed)` | Record a performance date between issuance and as-of, inclusive. One accepted observation per instance. Late-arriving evidence is permitted; prior observations and advances remain in history. |
| `ids`, `instance(id)` | Sorted IDs and immutable-by-public-API `.ObligationInstance` snapshot; unknown ID returns `.nil`. |
| `snapshot` | Fresh directory `INSTANCES` (array of scalar directories), `EVENTS` (copy of canonical event lines). |
| `history` | Independent array of event lines in accepted sequence. |
| `historyGraph` | `NODES` as `[nodeId,label]`; `EDGES` as `[from,to,'NEXT']`, per-instance chains; `DETAILS` indexed by node ID, with INSTANCE, KIND, ASOF, origin RULE/REVISION and DUE at issue, PERFORMED on observation. Node IDs stable for an append-only checkpoint lineage. |
| `checkpoint` | Dense array of versioned canonical event lines with header and terminal event count. |
| `restore(lines)` | Validate/replay into a temporary ledger, compare canonical encoding, replace current ledger only on success. No rule execution or source evaluation during replay. |

All commands return string statuses. `OK` changes state; `DUPLICATE` does not;
`ID_CONFLICT`, `INVALID_FIELD`, `INVALID_FINDING`, `INVALID_DATE`, `NOT_FOUND`,
`OUT_OF_ORDER`, `ALREADY_PERFORMED`, `LIMIT`, `INVALID_CHECKPOINT` reject without
appending an event. 10,000 accepted events maximum per ledger. Issuance retries
require the same original issue date and fields; a later re-evaluation is not the
same issuance request. No automatic ID generation or implicit issuance.

Instance attributes: `id`, `subject`, `ruleId`, `revision`, `action`, `issued`,
`due`, `asOf`, `performed` (zero means no recorded performance), `state`,
`violation`. The public attributes are read-only; ledger transitions create new
snapshots, leaving previously returned instances intact. `PENDING` holds through
the deadline, `OVERDUE` afterwards with no performance, `FULFILLED` means timely
performance and `LATE_FULFILLED` means performance after the deadline. The
violation flag is set for OVERDUE and LATE_FULFILLED. A timely but late-reported
observation can reconcile the current state to FULFILLED; the prior overdue
advance remains in the event log and can be reconstructed by replay. No explicit
cancellation, waiver, correction, recurrence, or late first issuance yet. No
implicit expiry of an issued obligation when its originating rule expires.

### Local checkpoint adapter

`.ObligationCheckpointFile~new` supports `saveNew(ledger,path)` and
`load(ledger,path)`. File format is LF-delimited `OBLIGATION-LEDGER/1`, canonical
ISSUE/ADVANCE/OBSERVE records (identifiers encoded as uppercase hex), `END n` and
final LF. It rejects absent/truncated/noncanonical/invalid replay, with
`NOT_FOUND`, `INVALID_CHECKPOINT` or `IO_ERROR` as appropriate; `saveNew` returns
`EXISTS` if the path already exists at its precheck. The caller controls paths
and must provide single-writer exclusion. This is a checkpoint, not an atomic
commit, fsync guarantee, cryptographic integrity proof or durable transactional
journal. Save to a new path and publish via an appropriate estate storage
adapter. No concurrent writer, crash or filesystem failure qualification.

### NormativeConflictReport

`.NormativeConflictReport~new~examine(outcomes)` takes the normative results
for ONE externally selected subject/scope at ONE as-of date. It reports
`STATUS` (`OK`, `INDETERMINATE`, `CONFLICT`), `CONFLICTS` (array of directories
with ACTION, LEFT, LEFT_REVISION, RIGHT, RIGHT_REVISION, ASOF), and `UNRESOLVED`
(array of original result objects). Active findings on exactly the same action
conflict if one prohibits and the other obliges or permits. Inactive, excused
and nonapplicable findings are ignored. Non-normative/failure or mismatched-date
results are unresolved; if definite clashes also exist, CONFLICT takes status
precedence, with unresolved evidence still returned. No precedence resolution,
implicit authority, action execution or multi-subject matching. No claim that an
OK report establishes legal compliance. The input and native plugins are trusted.

## Dev10 — authority projection and normative precedence

`::requires 'normative_precedence.cls'`. Optional companion to the normative plugin and obligation ledger; no existing language contract changes. Institutional Policy v0.8 remains the estate governance owner (publication, approval/delegation, rollout, revocation). This class consumes a **trusted in-process projection** of reviewed metadata. The reference strings are evidence identifiers, not verified signatures or authorization decisions. No direct Institutional Policy adapter yet. Never treat the output as legal certification, authorization to execute an action, or a waiver of an existing obligation.

`RuleAuthorityProjection` methods return status strings (OK, DUPLICATE, INVALID_FIELD, INVALID_DATE, UNKNOWN_AUTHORITY, UNASSIGNED_RULE, UNKNOWN_GRANT, GRANT_MISMATCH, SELF_OVERRIDE, LIMIT). All identity fields are nonempty native strings up to 256 characters, matched exactly; no wildcard, no implied priority based on authority kind. Four tables are append-only within a projection, capped at 4096 records each. Construct a new projection for a reviewed change. Caller owns the provenance, temporal version and publication identity of the projection.

| Method | Arguments | Purpose |
|---|---|---|
| addAuthority | id, kind, reference | Authority identity and evidence reference |
| assign | scope, ruleId, revision, authorityId, reference | Exact rule revision in exact scope |
| grant | id, higherAuthority, lowerAuthority, scope, action, from, until, reference | Explicit reviewed precedence capability for an action, inclusive YYYYMMDD dates |
| override | id, scope, winnerRule, winnerRevision, loserRule, loserRevision, grantId, reason | Rule-specific conflict override under a matching grant |
| assignment | scope, ruleId, revision | Copied declaration or .nil |
| snapshot | none | Copied AUTHORITIES, ASSIGNMENTS, GRANTS, OVERRIDES arrays |

Same-authority grants are allowed only when explicit. A grant does not itself override a rule. Overrides do not automatically transfer to newer revisions or other scopes/actions, nor extend transitively to other authorities. No separate hierarchy rank model is inferred. Multiple direct grants are retained in insertion order. Invalid reverse edges may be edited and inspected; the resolver rejects an applicable cycle before suppressing anything.

`NormativePrecedenceResolver~resolve(projection,subject,scope,asOf,outcomes)` accepts a dense array of at most 256 native `NormativeResult` objects for one caller-established subject, scope and evaluation date. Subject identity is not intrinsic to dev8 findings, so the caller must establish common subject provenance. `asOf` is an explicit valid YYYYMMDD date. Only applicable OK results with a recognized modality, matching state, nonempty action and an exact assignment are candidates. Inactive, excused and non-applicable findings are excluded; unknown or mismatched evidence is unresolved and blocks resolution. Duplicate rule IDs, including different revisions, fail preflight. Only conflicting modality pairs (obligation/permission versus prohibition for the same exact action) can trigger an override. The rule revision and grant must match exactly and the grant must be in effect on the evaluation date.

The resolver constructs a directed graph of applicable overrides. Deterministic topological processing rejects cyclic residual nodes before suppression. Otherwise, undefeated rules suppress their directly overridden rivals; a defeated rule cannot suppress a downstream rival. No transitive override is synthesized. Any residual incompatibility returns CONFLICT; EFFECTIVE is only populated for OK. Partial suppression in a CONFLICT report is explanatory, not authorization. An INDETERMINATE or PRECEDENCE_CYCLE report has no effective set or applied overrides. Invalid input and duplicate rule failures can return partial diagnostics only. This is a deliberately conservative policy calculus, not defeasible logic completeness or LegalRuleML conformance.

Report Directory: STATUS (OK, CONFLICT, INDETERMINATE, PRECEDENCE_CYCLE, DUPLICATE_RULE, INVALID_INPUT); SUBJECT, SCOPE, ASOF; FINDINGS (original native references examined), CANDIDATES, EXCLUDED, UNRESOLVED, ORIGINAL_CONFLICTS, OVERRIDES (FROM, TO, APPLIED, EVIDENCE), SUPPRESSED, SURVIVORS, CONFLICTS (residual), EFFECTIVE, CYCLE (topological residual, can include nodes downstream of a cycle), GRAPH. Graph uses NODES [revision-qualified key,label], EDGES [source,target,relationship], DETAILS keyed by node; edge kinds original-conflict, proposed-override, applied-override, unresolved-conflict. EVIDENCE carries exact grant, authority and assignment records and reason. Projection snapshots/evidence directories are detached; original results remain native references, not deep copies. Use report status before consuming EFFECTIVE. The resolver performs no actions, ledger mutation, approval, authorization, delegation or revocation.

The future Designer should show scope, date, revision and authority, original conflict and applied/rejected override, reference and reason. The report may be used to preview invalid graphs. A persistent obligation must be issued explicitly through the existing ledger, not automatically by precedence resolution. No retroactive cancellation of previously issued obligations.


## Explicit obligation disposition (dev11)

ObligationLedger~dispose(id, at, kind, actor, grantId, authority) accepts
CANCEL or WAIVE against an outstanding instance. An ObligationDispositionAuthority
projection requires an exact grant for subject, instance, rule revision, action,
kind and actor within an inclusive date range. The caller supplies reviewed grant
references and must establish their authenticity and the actor's identity.
The engine does not authenticate actors or grant institutional authority.

Disposed instances are terminal. Cancellation or waiver after the due date
retains the overdue violation. Performance already recorded cannot be disposed.
History graphs retain actor, grant and evidence references. Checkpoints with
dispositions use OBLIGATION-LEDGER/2; earlier /1 checkpoints remain readable.
Replay trusts checkpoint evidence and does not authenticate it. Storage remains
single-writer and lacks crash-safe publication. No automatic disposition is
inferred from precedence or rule expiry.


## Dev12 editor draft session

Require rule_editor_session.cls and construct
RuleEditorSession~new(plugin, bindings, source). The plugin implements the
existing language contract. The session holds a draft and a monotonically
increasing revision. It never evaluates or publishes a rule.

- inspect returns REVISION, SOURCE, STATUS, CODE, START, LENGTH, EXPECTED
  and GRAPH. GRAPH is available only for valid definitions when supported.
  Plugin syntax failures return PLUGIN_ERROR.
- edit(expectedRevision, start, length, replacement) returns OK, STALE,
  INVALID_EDIT, SOURCE_LIMIT or UNCHANGED. Ranges use one-based ooRexx
  string units, including insertion at length + 1. The maximum source size
  is 8192 units. Invalid intermediate drafts are allowed.
- completion(cursor) returns a detached directory with REVISION, CURSOR,
  START, LENGTH and CANDIDATES, or .nil when unavailable. Legacy item lists
  are normalized to LABEL, INSERT and KIND. Placeholder INSERT is .nil.
- acceptCompletion(expectedRevision, cursor, index) recomputes the
  candidates, rejects stale revisions and placeholders, and applies the
  selected replacement. Reinspect after any edit.
- definition returns LANGUAGE, VERSION, SOURCE and REVISION only for a
  valid draft. The host controls library changes and publication.

The host must keep plugin and binding definitions stable for the session
or recreate the session when they change. Revision checks cover draft text
only. Completion is prefix-based and may leave the suffix invalid.
Qt/ooDialog adapters must translate cursor offsets. This is a headless
consumer contract, with no implemented or qualified graphical editor.


## Dev13 draft test execution

RuleEditorSession~runTests(expectedRevision, ruleId, suite) explicitly runs a
RuleTestSuite against the current draft in a temporary engine and library.
The report contains STATUS, REVISION and TESTS (the existing suite report).
STALE, INVALID_INPUT, INVALID_DRAFT and PLUGIN_ERROR leave TESTS nil.
An invalid draft also returns its validation CODE. Test cases should reference
the supplied ruleId; other IDs produce NO_RULE. The temporary rule revision
is the draft revision as a string. The session and production library are
not modified. This operation runs trusted plugin and fixture code in-process;
it provides no security isolation or guarantee against external side effects.
