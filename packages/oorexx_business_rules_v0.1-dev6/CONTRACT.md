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
