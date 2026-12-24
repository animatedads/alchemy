# Plan42 extensions for complete ooRexx source representation

Architecture proposal for Tom Dyer, 18 December 2026  
Status — proposed, pending review

## Objective

Represent every construct in an estate SLAM as structured Plan42 wherever its
semantics can be defined. Preserve the exact original source as evidence.
Require explicit, executable language-specific semantics for constructs that
cannot be translated faithfully to another target. Achieving complete source
coverage and achieving portable execution are separate acceptance measures.

The current converter preserves all bytes in its source witness. On
P42hTree.cls it found 69 directives and reported 98 issues. Its structural
projection is incomplete. The current Plan42 1.2 validator primarily checks
vocabulary membership, so its success alone cannot establish correctness.

## Proposed changes

The names below are candidates for a versioned extension, subject to schema
review. Reuse existing operators wherever their contracts suffice.

| Area | Proposed representation | Required semantics |
|---|---|---|
| Source structure | `source_unit`, ordered `directive` records | Preserve package order, prolog, routine and class boundaries, modifiers, comments, encoding and byte spans. |
| Names and scope | `binding`, `scope`, `resolve` | Distinguish local, exposed, object, class and caller variable pools, stem and compound-tail lookup, and uninitialised values. |
| Assignment targets | `lvalue`, `assign` with structured target | Evaluate target components once in the specified order. Support compound variables, indexed properties and message assignment. |
| Expressions | extend existing `call`, `method`, `attribute`, `index` | Preserve receiver, argument positions, omitted arguments, message kind, evaluation order and dynamic names. |
| Operators | `operator` with explicit semantics profile | Preserve strict versus non-strict comparison, blank concatenation, numeric precision and fuzz, integer division and remainder. |
| Structured control | extend `if`, `select`, `while`, `until`, `for_range` | Model grouped clauses, guard evaluation, named loop targets, traversal order, loop bounds and increment evaluation. |
| Nonlocal control | `transfer` with kind and target | Represent return, exit, leave, iterate, signal and call to internal labels, including condition traps and resumption. |
| Conditions | `condition_handler`, `raise`, `resume` | Specify trap installation and removal, propagation, condition data, SIGNAL versus CALL, and cleanup rules. |
| Parsing | `parse` with source, template and options | Represent positional, relative, pattern, case, variable and omitted-target templates, including assignment order. |
| Objects | extend `class`, `method`, `new` | Preserve inheritance, mixins, metaclasses, visibility, guards, class methods, attributes, constants and method scope. |
| Dynamic execution | `dynamic_evaluate` | Represent INTERPRET and dynamic calls with explicit context, authority requirements and observable effects. |
| External boundaries | `external_binding`, `effect` | Identify requires, native routines, environments and host commands, with versioned dependency references and result/condition contracts. |
| Unrepresented syntax | `language_extension` | Carry structured tokens, source span, reason and versioned executable semantics provider. Mark unresolved capabilities explicitly. |

## Semantic contracts

### Source and identity

Each source unit has a content hash, encoding, line endings and ordered spans.
Each semantic node has a stable ID and a source reference. Preserve trivia in
a separate source map. Changes to a node invalidate the affected witness
region. Exact restoration must reject incompatible edits or use a qualified
source printer. Preserve original evidence alongside generated output.

### Scope and values

Resolve names through explicit scope descriptors. A compound name retains its
stem, tail expressions and lookup rules. Model missing arguments separately
from empty strings and nil. Preserve the distinction between an uninitialised
symbol and a value. Define numeric digits, fuzz and form as execution context
with changes scoped according to the source language.

### Control and evaluation

Represent evaluation order and side effects explicitly. Avoid translating
Rexx expressions into short-circuit operators unless their source semantics
permit it. Loop descriptors include initialisation, bounds, increment,
preconditions, postconditions and named transfer targets. Condition handlers
carry activation and continuation rules. Dynamic control flow may require a
control-flow graph with explicit instruction and continuation identities.

### Objects and dynamic operations

Class and method descriptors include visibility, dispatch mode, guard policy
and inheritance. Message sends preserve dynamic selector evaluation and
argument omission. Model object identity, mutation and aliasing. External
bindings require pinned package and provider identities. Dynamic evaluation
requires an explicit capability contract and is never executed by the
converter.

## Illustrative proposed JSON

These examples describe proposed nodes and are not valid Plan42 1.2 inputs.

### Compound assignment

```json
{
  "op": "assign",
  "target": {
    "op": "compound_ref",
    "scope": "local",
    "stem": "ITEM",
    "tails": [{"op": "var", "name": "INDEX"}],
    "uninitialised": "symbolic"
  },
  "value": {"op": "literal", "value": "ready"}
}
```

### Message with an omitted argument

```json
{
  "op": "method",
  "obj": {"op": "var", "name": "SERVICE"},
  "name": "SEND",
  "args": [
    {"op": "var", "name": "PAYLOAD"},
    {"op": "omitted_arg"},
    {"op": "literal", "value": "local"}
  ],
  "dispatch": "message"
}
```

### Parse template

```json
{
  "op": "parse",
  "source": {"kind": "arg", "index": 1},
  "options": {"case": "unchanged"},
  "template": [
    {"kind": "target", "name": "FIRST"},
    {"kind": "literal_pattern", "value": ","},
    {"kind": "target", "name": "REST"}
  ],
  "profile": "oorexx/5"
}
```

Template behaviour needs its own specification, including word splitting,
last-target remainder, offsets, variable patterns and multiple templates.
The example is a proposed representation, not a complete grammar.

## Compatibility and generation

Keep Plan42 1.2 readable. Introduce a declared extension version and semantic
profiles. Validate field shapes, scopes, references and operator contracts.
Backends publish support per node and semantic profile using native, emulated,
source-specific or unsupported status. Refuse generation when required
semantics lack an implementation. Preserve existing impl/impl_use for named
language-specific implementations with declared inputs, outputs, effects,
scope and conditions. Avoid moving raw method bodies into helper routines
when that changes EXPOSE, SELF or variable-pool behaviour.

Separate conversion evidence from execution authority. A source witness
proves recoverability of original bytes, while a generated target requires
independent behavioural qualification. Report coverage by node and by source
construct. Never count opaque source as structurally lifted.

## Development sequence

1. Specify the semantic profile and typed schemas for source units, bindings,
   expressions and assignment targets. Add validators and negative fixtures.
2. Integrate the estate's Rexx parser through an explicit pinned dependency.
   Traverse the full instruction and expression trees. Preserve source spans
   and record every unhandled construct.
3. Implement structured parsing, conditions, control transfers and numeric
   context. Qualify against small interpreter fixtures before broad harvesting.
4. Implement object and package semantics, dependency resolution and dynamic
   operations. Keep provider boundaries explicit.
5. Extend the ooRexx backend first. Add cross-target implementations only after
   defining equivalent observable behaviour and required runtime support.
6. Run every estate SLAM through lift, validate, lower and execute in an
   isolated estate emulator. Compare results, output, conditions, state
   changes and dependency resolution. Retain failure cases and exact pins.
7. Publish the capability matrix and round-trip ledger. Promote only after
   measured coverage and differential tests satisfy the acceptance criteria.

## Acceptance criteria

- Every byte is recoverable, with integrity verification.
- Every parsed source construct is mapped, explicitly source-specific or
  reported unsupported. No silent omission is permitted.
- Structural completeness requires zero unresolved nodes for the selected
  corpus. Byte recovery alone does not satisfy this requirement.
- Original and generated ooRexx agree on observable results and state in
  deterministic differential tests, including failure paths.
- Cross-target claims require separate tests for each target and semantic
  profile. Hardware, external services and nondeterminism require controlled
  fixtures and clearly stated limits.
- Every failure includes source location, construct, required capability and
  reproduction. Source-specific dependencies are pinned and resolvable.

## Evidence and references

- Estate Plan42 architecture and backend contracts — Rasen Falcon sphere
  `plan42`, articles `plan42.architecture`, `plan42.backend-contracts`,
  `plan42.spec-validation` and `plan42.cross-target`.
- Estate Plan42 compiler — `packages/plan42_alchemy_bridge_v0.1-dev10/tools/plan42c.py`,
  vocabulary and compatibility preflight.
- Harvest design — sphere `plan42-harvest`, articles
  `plan42-harvest.generalise`, `plan42-harvest.tables` and
  `plan42-harvest.gaps`.
- Baseline converter — `plan42_oorexx_converter_v0.1.zip`, partial
  structural lifting and exact source witness.

## Implementation candidate 0.2

The accompanying package implements a first source-specific profile on both
sides. The lift emits a source unit with ordered, byte-addressed segments.
The patched compiler validates that evidence and lowers the profile to ooRexx.
Existing Plan42 1.2 compilation remains available.

| Contract | Lift implementation | Lower implementation |
|---|---|---|
| References | Symbols, environment names, stems and compound tails | Render references with their source spelling semantics |
| Expressions | Numeric spellings, strict comparisons, arithmetic, calls, messages and omitted arguments | Render supported expression trees |
| Parsing | PARSE argument, variable, value and input templates with positions and patterns | Render the template and source selection |
| Scope | EXPOSE and DROP references | Render scope operations |
| Numeric context | NUMERIC DIGITS, FUZZ and FORM | Render numeric settings |
| Control | Loop and conditional headers, end clauses, labels, transfers and condition handlers | Render supported clauses in source order |
| Directives | Recognised directive kinds and operand tokens | Render supported directive tokens |
| Unhandled syntax | Explicit language_extension with original source span | Restore unchanged spans and refuse edits |

The compiler dispatches the candidate profile only to the ooRexx backend.
Other targets are rejected. Source hashes and baseline node hashes are
recomputed from the complete original unit during validation. Edited nodes
must survive a render-and-parse check. Original spans remain available as
evidence. Changed trivia and unstructured spans are rejected.

The implementation is a clause-oriented source profile. It does not yet
provide a resolved scope graph, a complete control-flow graph, executable
portable semantics, typed directive modifiers, or a full ooRexx grammar.
The profile retains source-specific constructs and cannot claim complete
structural coverage. Rendering edits requires review and runtime testing.
The proposed 1.3 name remains provisional.

### Qualification

The package includes automated tests for both paths, legacy validation,
rejected edits and source integrity. A live r13938 run compared original and
edited-generated programs using PARSE, NUMERIC, a loop and concatenation.
An estate P42hTree.cls file was restored byte-for-byte. These tests do not
establish estate-wide semantic equivalence.

### Next implementation work

Implement the typed scope and control-flow model, including condition
resumption, dynamic execution, full directives and object dispatch. Add
schema-level field validation and target-specific semantic profiles. Run
the full estate corpus through the emulator and retain per-construct
differential results before promotion.
