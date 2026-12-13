# ooRexx Business Rules v0.1-dev3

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
