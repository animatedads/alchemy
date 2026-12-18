# ooRexx Business Rules v0.1-dev13

Architecture: Tom Dyer. Implementation and documentation: ChatGPT.

Native standalone ooRexx prototype, tested on 5.3.0 r13938, Linux x86-64. No external package dependencies. Run `rexx test.rex` in this directory (with the ooRexx runtime on PATH). No code is generated or evaluated from rule strings.

```rexx
engine = .BusinessRulesEngine~new
engine~register(.NumericDecisionPlugin~new)
engine~register(.LiteralDecisionPlugin~new)
bindings = .RuleBindings~new
bindings~declare('customer.age','CUSTOMER','AGE','NUMBER')
rule = .Rule~new('age','NUMERIC-DECISION','1', -
  'WHEN customer.age GE 18 THEN APPROVE ELSE REJECT')
engine~library~add(rule)
objects = .directory~new
objects~customer = .Customer~new(18)
engine~monitor = .RuleMonitor~new(100)
outcome = engine~evaluate('age',objects,bindings)
say outcome~status outcome~value
::requires 'business_rules.cls'
::class Customer
::attribute age get
::method init
  expose age
  use strict arg age
```

## Delivered

- First-class rule objects and mixed-language in-memory library; duplicate IDs rejected. Rule identity, language ID/version, original definition and revision.
- Plugin dispatch on language ID and version. Registration checks presence of required methods; no claim of semantic conformance merely from registration.
- Two independent reference languages: `NUMERIC-DECISION/1` (one comparison and two outcomes), `LITERAL-DECISION/1` (ACCEPT or DECLINE, interoperability witness). Neither is a standard language implementation.
- Shared declared native-object bindings, using ooRexx method examination and message dispatch. Numeric getter values only; one method step per binding. Rule source cannot select undeclared methods. Caller must ensure declared methods are appropriate and side-effect-free. Plugins are trusted in-process code, not sandboxed.
- Parser validation, contextual completion, static graph and branch trace; bounded monitoring snapshot. No business object values recorded by the supplied monitor.
- 49 executable assertions in `test.rex`; observed output in `test.log`.

## Scope boundaries

No full DMN or FEEL implementation, nor Datalog, SBVR, RuleSpeak, DRL, ACE, Catala or LegalRuleML implementation yet. Numeric comparisons use ooRexx numeric precision 34; no claim of arbitrary precision or legal/accounting suitability. No nested examination, multi-rule inference, publication workflow, persistence, concurrency qualification, estate emulator or actual UI integration yet. No external network services or infrastructure required for this prototype. Missing rule currently returns .nil; all selected-rule outcomes have explicit status. Only a single diagnostic is returned per validation. No formal regulatory compliance checker is implemented; parser and binding compliance are not legal compliance. Monitoring is in-memory and records selected-rule outcomes, not a durable audit log. See CONTRACT.md.

## Dev2 extension

`feel_rules.cls` implements a restricted FEEL 1.5-inspired profile, registered as `FEEL/1.5-profile1`, not full FEEL or OMG-certified conformance. Supports a single comparison of a declared numeric path to a signed plain decimal literal, then/else scalar literals. No comments, escaped strings, exponent notation, arbitrary expressions, functions, lists, dates, null semantics or general context navigation. The decimal profile limits the literal's unsigned textual length to 34 characters. Native ooRexx scalar strings do not retain a separate FEEL boolean/number/string type tag. Missing getter values use the common UNKNOWN result rather than full FEEL null semantics. These are explicit restrictions and compatibility gaps. `lex` publishes token kind, source text, start and length; `complete` adds structured CANDIDATES; `graph` adds SPANS. The language plugin is independent of the reference plugins.

`rule_tests.cls` provides `.RuleTestCase` and `.RuleTestSuite`: expected status/value, fixture factory, actual status/value, revision and trace. Fixture factories are trusted and must create fresh objects; this does not isolate actions or guard against side effects. Comparison is ooRexx strict equality and not deep object equality. A missing rule is represented as NO_RULE within the test runner. Test runner does not pin revisions, disable engine monitors, or claim durable replay. Use a dedicated test engine and fixtures, not a production engine.

Run `rexx test.rex`, `rexx test_feel.rex`, `rexx test_suite.rex`. 82 regression assertions (49 + 27 + 6); test suite includes two intentionally failing business cases to exercise failure reporting. See observed logs. Actual Qt6/WASM Designer, estate adapters, emulator, full standards conformance and compliance validation remain unqualified.

## Dev3: recursive expression profile

`feel_expression.cls` adds `FEEL/1.5-profile2` alongside (not replacing) profile1. Register `.FeelExpressionPlugin~new`. A recursive precedence parser constructs a typed expression tree without evaluating generated source. The supported grammar covers plain decimal and unescaped string/Boolean literals, declared numeric object paths, grouping, unary minus, `+ - * /`, comparisons, `and`, `or`, `abs(expression)`, `not(expression)`, and nested `if ... then ... else ...` expressions. Branches must have the same static type; ordering comparisons are numeric only. The two supported functions are not a general function registration interface. `and` and `or` short-circuit left-to-right; unknown input propagates when encountered. This is deliberately not complete FEEL semantics (including FEEL null and three-valued logic). Division by zero returns ERROR. ooRexx decimal arithmetic uses 34 significant digits; not an exact arbitrary-precision decimal engine.

Example:

```text
if customer.age >= 18 and customer.debt < 5
then abs(customer.debt - 10) * 2
else 0
```

`validate` performs syntax, declared-path and static type checks. Prefix completion uses the parser to reject candidate insertions already known to be invalid, and offers operators needed to turn numeric expressions into Boolean comparisons. Completion remains a prefix service, not exhaustive grammar lookahead or proof of full-suffix validity; incomplete nested expressions can still offer candidates whose eventual types are unsuitable. Always revalidate after editing. Validation returns one diagnostic. `graph` produces AST-derived source spans (including parentheses), and trace includes only visited node IDs. `FeelTypedResult~valueKind` distinguishes NUMBER, BOOLEAN, STRING without changing the native scalar API. Results of other plugins are unchanged. AST node IDs are local to a parse; same definition and profile produce the same IDs. Source text is limited to 8192 string units, 256 tokens and nesting depth 32. Trusted getters and plugins are still not sandboxed. No standard conformance claim.

Run `rexx test_expression.rex` as well as the three earlier suites. Native qualification: 131 assertions (49 + 27 + 6 + 49), all passed with ooRexx 5.3.0 r13938. The four logs in this package are the observed outputs. See integration.json for Autobuild test entry points. Datalog, full FEEL/DMN, actual ooDialog UI, external compliance checks and estate/emulator integration are outstanding.

## Dev4: positive Datalog profile

Register `.DatalogPlugin~new` (`DATALOG/positive-1`). This independent native ooRexx interpreter supports ground facts, positive Horn clauses, variables, conjunctive bodies, a single final query, repeated-variable unification and recursive least-fixed-point inference. No generated Rexx code is executed.

```text
owns(holding, subsidiary).
owns(subsidiary, division).
controls(X,Y) :- owns(X,Y).
controls(X,Z) :- owns(X,Y), controls(Y,Z).
?- controls(holding,Y).
```

The answer is an array of directories, one per matching variable binding; Y has values subsidiary and division. An empty array is an OK result with no matching fact; a successful ground query returns one empty directory. `valueKind` is RELATION. Proof nodes identify derived facts and their producing clause; premise edges identify the first discovered derivation, not every alternative proof. The static clause graph may contain cycles; the first-witness proof graph is acyclic. Proof nodes contain fact values, including external observations: handle as business data. The common monitor only retains clause IDs for successful Datalog evaluations, not the proof payload.

The profile's extension `external age.` declares a unary predicate sourced from a caller-approved numeric getter binding named `age`; use `bindings~declare('age','CUSTOMER','age','NUMBER')`, then supply the native object under CUSTOMER. The imported value must be an unsigned integer string. All constants are exact lexical symbols or unsigned integer strings (leading zeros remain significant). No decimal coercion, quoted strings, anonymous variables, negation, aggregates, functions, arithmetic, disjunction, multi-query programs, or general relation-valued native-object adapter. Missing external data gives UNKNOWN, not an empty relation. Undefined predicates have no facts. Predicate names start lowercase and variables uppercase, both use ASCII letters/digits/underscore thereafter. `external` is reserved. This is a restricted positive Datalog implementation, not full dialect conformance.

Validation checks syntax, arity consistency, head-variable range restriction and declared external bindings. Completion uses the same parser, prefix matching, known predicate names and declared external bindings. It returns structured candidates, but placeholders and prefixes do not guarantee suffix validity. Lexing exposes source locations; semantic errors currently sometimes mark the entire source. Proof graphs and static graphs have distinct node namespaces (`fN` and `cN`). Each fact node links to its static producing clause. Evaluation is bounded to 8192 source units, 1024 tokens, 16 body atoms per clause, 2048 distinct facts and 200000 matching attempts (including the query). An exceeded inference budget returns ERROR and no answer, though a partial proof may remain for diagnostic use. The naive fixed-point join is intended for small rule libraries; no performance or concurrency claim.

The headless `RuleTestCase` constructor accepts an optional sixth `comparator` object implementing `matches(expected,actual)`. Existing scalar tests retain strict equality. `.DatalogAnswerComparator~new` compares unordered binding rows with multiplicity and exact key/value equality. This is not a general deep object equality service. Run `rexx test_datalog.rex`; all five test entry points in integration.json are intended for native Autobuild. No actual Qt6/WASM UI, distributed emulator, cross-language inference, compliance policy engine, or accepted estate integration is claimed.

## Dev5: native object networks and relational bindings

Existing plugin registrations and five regression suites are retained. The shared RuleBindings service now accepts explicitly declared getter chains and separate collection projections. No application object is required to inherit from an engine class.

```rexx
bindings~declarePath('customer.child.balance','ROOT', -
  .array~of('child','balance'),'NUMBER')
bindings~declareRelation('owns','ORG',.array~of('members'), -
  .array~of(.array~of('identity'),.array~of('child','identity')))
engine~register(.DatalogRelationPlugin~new)
```

With native objects under ROOT and ORG, the scalar path is usable by existing FEEL plugins, and DATALOG/positive-2 can infer relationships over the returned member array:

```text
external owns.
controls(X,Y) :- owns(X,Y).
controls(X,Z) :- controls(X,Y), owns(Y,Z).
?- controls(holding,Y).
```

`owns` has declared arity two, visible to parser validation and editor completion. The original positive-1 profile does not accept collection bindings. The projected values are exact lexical atoms: unsigned integer strings or identifiers beginning in lowercase, excluding the reserved `external` token. Callers supply stable business identifiers using ordinary getters; object reference identity, automatic graph crawling, arbitrary collection types, joins over native references and collision detection of business identifiers are not implemented. The same finite inference budgets as dev4 apply. Each collection projection accepts a dense one-dimensional ooRexx Array (including empty), maximum 2048 rows, 1–16 columns, and at most 16 declared method steps per chain. Empty chains mean the current object. A missing root, nil intermediate/leaf, or sparse row is UNKNOWN; wrong types, missing methods, invalid atoms, getter exceptions and limits are ERROR. Each projection is fully validated before its facts enter inference. Earlier independent source facts or projections may appear in diagnostic partial proofs, but non-OK results have no answer. Getter calls are trusted and are not transactional or sandboxed; no guarantee of an atomic snapshot across changing objects or relations. Bindings copy declaration arrays. Scalar path kinds remain NUMBER only. Method names in new chains are restricted to ASCII letters, digits and underscore; legacy declare now applies the same restriction. No changes to the application object classes are required.

Run `rexx test_relations.rex` as well as the existing five tests. 223 assertions total (184 retained + 39 new). Observed logs included; local native ooRexx 5.3.0 r13938 qualification only. Estate introspection adapter, object identity, monitoring integration, actual Designer UI, emulator, Autobuild acceptance and complete language standards remain outstanding.

## Dev6: three independent hierarchy views

Rules can be associated with actual application Class objects, subclassed as native
Rule objects, and organised into independent named groups. Existing language
plugins and their registration keys are unchanged.

```rexx
library = engine~library
library~add(.EligibilityRule~new('age','NUMERIC-DECISION','1', -
    'WHEN subject.age GE 18 THEN APPROVE ELSE REJECT'))
library~associate(.Customer,'Age','age')
library~add(.PricingRule~new('standard-price','LITERAL-DECISION','1','ACCEPT'))
library~add(.PricingRule~new('premium-price','LITERAL-DECISION','1','DECLINE'))
library~associate(.Customer,'Price','standard-price',.true)
library~associate(.PremiumCustomer,'Price','premium-price',.false,.true)
library~addToGroup('Finance/Credit','age')
library~addToGroup('Compliance/UK','age')
bindings~declare('subject.age','THIS','age','NUMBER')
resolution = engine~resolveApplicable(customer)
report = engine~evaluateApplicable(customer,.directory~new,bindings)
```

Associations use Class object identity, not class name. The slot is a case-sensitive
semantic key distinct from the rule ID. All applicable ancestors, including mixins,
are examined. An inherited slot is protected by default. Every applicable pair of
ancestor/descendant declarations for the same slot must permit and explicitly
request replacement, respectively; an unresolved pair of incomparable maximal
classes is a conflict. No precedence is inferred from registration order or the
order of superclasses. A common descendant can explicitly replace both if both
permit it. This conservative policy rejects invalid intermediate overrides too.
A declaration with the override flag but no applicable ancestor is treated as local.

`resolveClass`/`resolveObject` return a RuleClassResolution with slot evidence,
selected rule IDs and class graph. `effectiveIds` is empty if any slot conflicts;
`evaluateApplicable` runs no rules in that case. A rule shared by multiple effective
slots is evaluated once, in first-slot order (sorted slot names; not dependency
order). Individual non-OK executions cause aggregate RULE_FAILURE; all selected
rules are still evaluated. `THIS` is a reserved root for this entry point; a
conflicting caller binding is rejected and the caller's directory is not changed.
Direct `evaluate(id,...)` remains explicit evaluation independent of applicability.

`DecisionRule`, `EligibilityRule`, `PricingRule`, `ConstraintRule`, `InferenceRule`,
`ObligationRule`, and `ProhibitionRule` are native subclasses, independent of the
language of their definitions. They are presently semantic labels, not automatic
normative enforcement or different execution algorithms. `RuleClassGraph` may
inspect either business classes or Rule subclasses. Its native class references
are local process identities, not persistent or distributed identifiers.

Groups are slash-separated, case-sensitive paths and do not affect execution.
A rule can appear in many groups; the group graph has one node per rule, with
several incoming membership edges. No implicit execution, authority or override
permissions come from group membership. See CONTRACT.md for the callable API.

Run `rexx test_classes.rex` plus all six prior suites. 297 assertions total
(223 retained + 74 new), locally run on 5.3.0 r13938. Actual Designer rendering,
class-aware test-suite fixtures, cross-language dependency execution, authorisation
of association changes, durable identifiers and estate/emulator qualification are
not implemented. Trusted in-process API, not an access-control boundary.


## dev7: cross-language dependencies

Register exact rule-ID dependencies on the library, independent of language and grouping.

```rexx
library~dependsOn('infer','age')
library~dependsOn('final','infer')
bindings~declare('age','RULE:age','value','NUMBER')
bindings~declarePath('answer.count','RULE:infer',.array~of('value','items'),'NUMBER')
report=engine~evaluatePlan(.array~of('final'),objects,bindings)
```

`RULE:<id>` is a reserved root namespace for plan execution. Only successful direct prerequisites are exposed to each consumer as native RuleResult objects, through the existing approved bindings. A FEEL value can be consumed by Datalog, and a Datalog result array's count by FEEL. No text conversion or new common rule language. A non-OK prerequisite blocks dependent rules, but independent branches can continue. A graph cycle, unknown target, missing plugin or invalid definition in the requested closure prevents the whole plan from starting. `evaluateApplicable` now takes dependencies into account when effective rules declare them; it rejects non-effective class-associated prerequisites rather than silently reinstating an overridden rule. Unassociated helper rules are allowed. `evaluate` remains a single-rule API. See CONTRACT.md for the exact boundary.

Run `rexx test_dependencies.rex`. All 80 new assertions and the previous 297 assertions pass locally on ooRexx 5.3.0 r13938 (377 total). All eight logs and the Autobuild integration manifest are included. No distributed, Designer or authorization qualification. The dependency graph is not a security boundary; library, objects, bindings and plugins are trusted and must remain stable during a run. No transaction, snapshot isolation, cancellation or result-value deep copies.

## v0.1-dev8 — normative snapshot plugin

Adds `normative_rules.cls` and `test_normative.rex`. Register
`.NormativeRulePlugin~new` as `NORMATIVE/snapshot-1`; previous profiles remain
unchanged. See the normative section of CONTRACT.md for the exact grammar,
editor interface, finding semantics and scope.

Example:

```
oblige pay from 20260101 until 20261231 asof clock.today when invoice.approved unless invoice.hold by 20261215 observed invoice.paid
```

Supply an explicit evaluation date and native getter bindings for condition,
exception and observation date (0 means explicitly no performance). A late or
missing-after-deadline payment produces a `VIOLATED` finding with execution
status `OK`. FEEL may consume the numeric `violation` getter through a declared
`RULE:<id>` dependency. The monitor includes a scalar finding summary without
changing earlier events' shape. No rule performs the action it names.

Local qualification: ooRexx 5.3.0 r13938, 437 assertions across nine native
suites (377 previous, 60 normative). Autobuild manifest includes all nine.
Restricted local grammar, not a standard-language implementation; no lifecycle
ledger, policy conflict resolution, legal certification, Designer or distributed
qualification. Architecture Tom Dyer; implementation ChatGPT.

## v0.1-dev9 — persistent obligation instances

Architecture: Tom Dyer. Implementation: ChatGPT.

Adds `obligation_ledger.cls`: explicit lifecycle, immutable instance snapshots,
canonical checkpoint/replay, optional local native ooRexx checkpoint file adapter,
chronological graph output and report-only normative conflict detection. No
existing language or engine dispatch changes. Example:

```rexx
ledger = .ObligationLedger~new
result = engine~evaluate('pay', objects, bindings)
say ledger~issue('invoice-123/payment-1', 'invoice-123', result)
say ledger~advance('invoice-123/payment-1', 20270101)
say ledger~observe('invoice-123/payment-1', 20270101, 20261220)
say ledger~instance('invoice-123/payment-1')~state
adapter = .ObligationCheckpointFile~new
say adapter~saveNew(ledger, 'ledger-checkpoint-001.txt')
restored = .ObligationLedger~new
say adapter~load(restored, 'ledger-checkpoint-001.txt')
```

Requires a PENDING oblige result at issuance. The explicit evaluation and
performance dates are authoritative caller inputs. Conflict reporting only
identifies incompatible active modalities; it does not choose a winning rule.
See CONTRACT.md for exact semantics, status values and limitations. Native local
checkpointing is not an atomic or authenticated storage service; callers must
supply single-writer exclusion and durable publication. No estate emulator or
Designer qualification. `test_ledger.rex` covers 78 assertions, all 437 earlier
checks retained (515 total), on ooRexx 5.3.0 r13938. The Autobuild manifest includes
all ten test entries.

## Dev10 — explicit authority and precedence

Adds `normative_precedence.cls` and `test_precedence.rex`. The governance substrate remains Institutional Policy v0.8; dev10 is a standalone projection and resolver, not a second publication/authorization system. See CONTRACT.md for exact scope, date, revision, provenance and conflict semantics.

```rexx
projection = .RuleAuthorityProjection~new
projection~addAuthority('LAW','STATUTE','source-L')
projection~addAuthority('POL','CORPORATE','source-P')
projection~assign('UK','pay','8','LAW','approval-A')
projection~assign('UK','stop','2','POL','approval-B')
projection~grant('G1','LAW','POL','UK','pay',20261201,20261231,'review-G1')
projection~override('O1','UK','pay','8','stop','2','G1','Reviewed exception')
report = .NormativePrecedenceResolver~new~resolve( -
    projection,'invoice-123','UK',20261214,.array~of(payment,prohibition))
say report['STATUS']
::requires 'normative_precedence.cls'
```

`payment` and `prohibition` above are native normative results for the same caller-established subject and date. An authority label, or even a grant, is insufficient without the rule-specific override. Unknown evidence and cycles block the effective result. The graph retains the original conflict, the proposed edge, and any applied override. Defeated rules cannot defeat other rules. An override does not alter original results or existing ledger instances. Native test: `rexx test_precedence.rex`. No verified governance adapter, persistent authority catalogue, estate emulator or Designer qualification yet.

Dev10 qualification: 602 assertions across eleven native test entry points (515 retained + 87 precedence). All passed on ooRexx 5.3.0 r13938 Linux x86-64. Local qualification only; direct Git DNS unavailable. Institutional Policy README reviewed to retain the existing governance ownership; no live integration exercised.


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
