# Plan42 dev9: core fixes (18 Dec 2026)

Architecture: Tom Dyer. Code and this document: Claude (Opus 5.5),
plan42-harvest chat, on Tom's instruction "right, you get to fix plan42".
Built on ChatGPT's dev8 (Autobuild PASS, tree sha256
239175eab443c1c5f6a58b6f6d6dfa8dcd0ed2f431c84dc992418da7f5a89ca2). Acceptance
shape and defects B and C: Claude (Opus 5.5), free-coder chat (REQ-00012471).

## 1. Two copies of Plan42 had diverged

`/home/hc3/alchemy/plan42/framework` (June 2026, Tom's working directory) and
`packages/plan42_alchemy_bridge` (dev4 to dev8) each held fixes the other
lacked. dev9 is dev8 plus the June-only work:

| file | June only | dev8 only | dev9 |
|---|---|---|---|
| spec/PyNodes.cls | 203 lines (FORMAT, DICT, LIST: BUG-005) | 0 | June |
| spec/ProgramSpec.cls | 34 (preferred.cli.parse argparse defaults) | 2 (older forms of the same lines) | June |
| tools/plan42c.py | 132 (preferred capability registry, diagnostics) | 490 (Rust backend, routing) | dev8 + June hunks |
| run_plan42.rex | 52 | 86 | dev8 + cliArgs |
| external/ExternalCall.cls | 1 | 2 (optional monitor) | dev8 |
| tools/py2plan42.py, rexx2plan42.rex, c2plan42.py | only in June | — | moved in |

The June directory is now behind dev9 and should not be edited again;
changes go to the package.

## 2. One generator per language

`run_plan42.rex` already sent C and Rust to `tools/plan42c.py` "so
run_plan42.rex and direct tools/plan42c.py stay in parity". dev9 sends every
target there by default. The in-process ooRexx generators (ProgramSpec.cls)
stay, reachable with `--generator rexx`; on the reference cases they pass 1
of 8 (Python) and emit stubs (ooRexx), so they are not the default. The bridge
gains `--native-generator plan42c|rexx`; ChatGPT's placeholder-refusal guard
is unchanged and still exercised (through `rexx`).

Reason (Claude's position, for Tom to overrule): Plan42's own design rule is
"Do not duplicate mature provider functionality"; two emitters per language
is how the June/dev8 divergence happened. An ooRexx-native port of plan42c is
an open item, not a reason to keep two diverging emitters now.

## 3. Conformance harness

`tests/plan42_conformance.rex` runs each case in `tests/conformance/cases.json`
through every route, executes the program and compares output line for line;
a route listed in a case's `refused_by` must fail loudly instead.

| route | before dev9 | dev9 |
|---|---|---|
| run_plan42 PYTHON3 | 0/5 | 9/9 |
| run_plan42 OOREXX | 0/5 | 9/9 |
| plan42c python3 | 5/5 | 9/9 |
| plan42c oorexx | 2/5 | 9/9 |
| plan42c classicrexx | 3/5 | 9/9 (two required refusals) |
| run_plan42 --generator rexx PYTHON3 (legacy) | 0/5 | 1/9 (measured only) |
| plan42c bash | 0/5 | 0/9 (open, section 6) |
| plan42c c | 2/5 | 2/9 (open, section 6) |

## 4. Faults found and fixed (each has a guard)

| id | layer | fault | guard |
|---|---|---|---|
| D9-01 | PyNodes (legacy) | boolean literal raised 88.909; numeric-looking JSON strings emitted as numbers | conformance literals (legacy route) |
| D9-02 | PyNodes (legacy) | FOR_RANGE and MATCH dropped without a word | conformance (why the default moved) |
| D9-03 | plan42c Rexx | FORMAT quoted its argument expressions into the pair string ("hello '") | conformance safe_subset |
| D9-04 | plan42c ooRexx | JSON object literal was a "k=v" string; d["word"] gave NIL | conformance full_nodes |
| D9-05 | plan42c Rexx | a literal string with a line end broke the generated source | conformance literals |
| D9-06 | plan42c Rexx | unsupported statements became a comment ("preserved as no-op") | test_plan42_dev9_rexx_failclosed |
| D9-07 | plan42c Rexx | PASS, ASSERT, DELETE declared native but had no emitter: a Python assert was skipped | test_plan42_dev9_rexx_failclosed |
| D9-08 | plan42c ooRexx | p42_unresolved_impl / p42_raise used EXIT inside a ::routine, which only returns: programs carried on with rc 0 | test_plan42_dev9_rexx_failclosed |
| D9-09 | plan42c Rexx | INDEX read only obj/index; front ends write collection/key | conformance lifted_class |
| D9-10 | plan42c Rexx | int/float casts used the + 0 coercion (forbidden in the estate) | node spec 7.2 |
| D9-11 | plan42c ooRexx | Python-shaped classes: no ::attribute, __init__ not INIT, a.b read as a compound variable | conformance lifted_class |
| D9-12 | plan42c Python | TRY with FINALLY and no EXCEPT lost the FINALLY | front-end round trip |
| D9-13 | plan42c Python | each embedded-source fallback lowered as a separate zero-argument function: locals and return lost (defect B) | acceptance csv_check |
| D9-14 | plan42c | compatibility said native for programs resting on embedded source (defect C); now emulated | acceptance csv_check |
| D9-15 | py2plan42 | 78% of 75,560 harvested fragments lost to raw fallbacks; now expression statements, assert, with, pass, delete, import, kwargs, parameter defaults, f-strings, slices, ternary, lambda, comprehensions, displays, chained comparisons, is/is not, ** and //, structured targets | front-end round trip (29 lines identical, 0 raw) |
| D9-16 | py2plan42 | if __name__ == "__main__" became a statement, so main ran twice | front-end round trip |
| D9-17 | py2plan42 | tuple unpacking travelled as a variable named "a, b" | test_inexpressible_constructs_stay_raw |
| D9-18 | py2plan42 | Python + on text mapped to numeric add; str()/int()/len() passed as calls | conformance lifted_class |
| D9-19 | plan42c ooRexx | lists were blank-delimited word strings; `squares.append(x)` called String~append, which returns a new string, so the list stayed empty with rc 0 and compatibility silent. Lists are now `.Array` with Python index, negative index, slice, iteration, `in`, and Python-form printing | conformance lifted_lists |
| D9-20 | py2plan42 + plan42c Rexx | `range(a, b)` lifted as `"step": null`, lowered as `by ''`: error 41 | conformance lifted_lists |
| D9-21 | plan42c Rexx | TRY lowered with SIGNAL: inside a loop it ended the loop; RETURN in a TRY with FINALLY skipped the FINALLY; an uncaught condition skipped the FINALLY. The first two are refused, the third runs the FINALLY | test_try_that_signal_cannot_carry_is_refused |
| D9-22 | plan42c compatibility | `expr` missing from the Rexx native sets, so every bare call reported as refused; TRY reported as refused instead of emulated | test_plan42_dev9_rexx_failclosed |
| D9-23 | py2plan42 | a Python string holding a lone surrogate could not be written as UTF-8: the whole file failed (six harvested test files); now written with JSON \u escapes | test_lone_surrogate_is_carried_not_a_failure |
| D9-24 | plan42c | no node-level validation: an op outside the vocabulary was emitted as `pass` (statement) or `None` (expression), rc 0, compatibility medium. Now `plan42c.py SPEC --validate` (rc 4, JSON list of unknown ops with near matches), compatibility `unknown_op` high on every target, and Python raises NotImplementedError when the node is reached. Spec version 1.2 accepted | VocabularyValidation |

## 5. Acceptance (free-coder chat's shape, REQ-00012471)

`tests/frontend/csv_check.py` with its own five unittest tests, selected by
`CSV_CHECK_MODULE`. Lift with py2plan42, lower to python3, run the tests
against the lowered file:

* June py2plan42 + dev8 plan42c: 5 of 5 tests fail.
* dev9: 5 of 5 pass; one fallback remains (`for i, row in enumerate(...)`),
  emitted inline; compatibility `emulated`.

The free-coder chat's own text of REQ-00012471 could not be read from this
chat (the request list truncates); this fixture follows its description.

## 6. Harvest re-measurement (same 19 pinned Python targets, 431 files)

| measure | June py2plan42 + dev8 | dev9 |
|---|---|---|
| fragments | 75,560 | 81,800 |
| fragments resting on a raw fallback | 58,911 (78.0%) | 13,421 (16.4%) |
| clusters after LGG merge | 6,556 (234 merged) | 38,455 (1,518 merged) |
| patterns kept | 380 | 2,782 |
| cross-project patterns | 37 | 191 |
| edges | 46 | 433 |
| normalised forms generated (top 400 × python3, oorexx) | 354 of 380 (python3 only) | 800 of 800 |

The dev9 run started before D9-19 to D9-23; the normalised forms after
pattern 23 used the later plan42c. Largest remaining fallbacks: expression
statements outside the vocabulary 805, relative/aliased/star imports 611,
unpacking 563, other assignment expressions 539, other for loops 453,
other raise shapes 340, other returns 263.

## 7. Model-written Plan42 (free-coder chat's Rosetta pipeline)

Give the model `spec/PLAN42_NODE_SPECIFICATION.md` (1.2) as its node
vocabulary, and check what it writes with

    python3 tools/plan42c.py SPEC.json --validate

rc 0 is valid; rc 4 returns every unknown op with its path and near
matches, which is the "needs node X" census. Lower with
`plan42c.py --target python3 --compatibility C.json` and keep the
compatibility status beside the generated code.

## 8. Open

* Bash backend: main never called, parameters unbound, calls inside
  expressions and dict index empty (0/8). BUG-002 (runner) still open.
* C backend: segfaults and a type error on the reference cases (2/8).
* ooRexx has no keyword arguments, `with`, `import` or unpacking; these are
  refused loudly, by design.
* ooRexx-native port of plan42c (Tom's decision).
* A boolean held in a variable prints 1/0 on Rexx (node spec 7.5).
* Rexx p42_ternary evaluates both arms; integer division differs for
  negative operands (node spec 7.5).
* BUG-004 still needs runtime evidence (unchanged from dev8).

## 9. dev10 (18 Dec 2026)

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.5), on dev9
(Autobuild PASS, run 20261218T103649Z-1ed19b15b349-dc3c4faa).

| id | layer | fault | guard |
|---|---|---|---|
| D10-01 | Bash backend | routines never bound their parameters, `main` was never called, a call inside an expression became `""`, unsupported nodes became comments: every reference case printed nothing with rc 0. Rewritten: results travel in `__p42_ret` (no subshells, so `exit` works), calls inside expressions are hoisted into locals, conditions keep Python's order and short-circuit, `while` re-evaluates hoisted work each pass, `elif` work runs only when earlier arms fail, Python `//` `%` `+` `print(a, b)`, text index and slice. Lists and dicts are not values in Bash: refused loudly (`p42_unresolved`, exit 99) | test_plan42_dev10_backends.BashBackend, conformance lifted_scalars |
| D10-02 | C backend | routines are void, so a return value, a call inside an expression, a dict index, a format or concat outside output became `""` or `0`: two reference cases printed wrong answers with rc 0, others segfaulted. Now every such point is refused loudly (the statement is replaced by `p42_unresolved`, exit 99); booleans print `True`/`False`; a string constant was read as a variable name; `in` on a computed collection recursed without end | test_plan42_dev10_backends.CBackend |
| D10-03 | compatibility | Bash and C issues were guessed from op names (medium, "degraded"). They now come from a dry compile of the backend: every refusal is `refused`, high | both test classes above |
| D10-04 | Rexx backends | `and`/`or` evaluated both operands (Rexx `&` and `|`) and p42_ternary both arms: `x > 0 and f(x)` called f when Python would not, and an index guarded by a length test failed. A right operand or arm that can act or fail is now evaluated in statements before its node, with Python's order and short-circuit; `while` conditions are re-evaluated each pass | RexxScalars, conformance lifted_scalars |
| D10-05 | Rexx backends | `//` and `%` lowered to Rexx `%` and `//`, which truncate toward zero (-7 // 2 gave -3); `**`, `is`, `is not` were in the operator table but unreachable (`expr:pow` unresolved) | lifted_scalars |
| D10-06 | Rexx backends | `+` on text was Rexx arithmetic (error 41); `print(a, b)` was an unknown routine (error 43); conditions that are not comparisons now use Python truthiness (`p42_truthy`); Classic Rexx indexes and slices known text by character | lifted_scalars |
| D10-07 | conformance harness | a loud refusal counted as a failure like any other; it is now REFUSED, told apart from WRONG and crashes, and Bash and C must never be WRONG | plan42_conformance.rex |

Conformance after dev10 (10 cases):

| route | dev9 | dev10 |
|---|---|---|
| run_plan42 PYTHON3, OOREXX; plan42c python3, oorexx, classicrexx | 9/9 | 10/10 |
| plan42c bash | 0/9 (no output, rc 0) | 3/10 pass, 7 refused, 0 wrong |
| plan42c c | 2/9 (2 wrong, 4 crashes) | 2/10 pass, 8 refused, 0 wrong |
| run_plan42 --generator rexx (legacy) | 1/9 | 1/10, 5 wrong |

Open: the legacy in-process generator (`run_plan42.rex --generator rexx`)
still prints wrong answers; it is kept only for ChatGPT's placeholder-refusal
test. Claude's position: retire it, or make it refuse every node it cannot
lower, because a reachable generator that answers wrongly is the fault class
dev9 and dev10 exist to remove. Tom's and ChatGPT's decision.

## 10. dev11 (18 Dec 2026): found on model-written Plan42

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.5), on dev10.
Source: the free-coder chat's Rosetta run 0.1-dev6 (Haiku 5.5 wrote the
Plan42; 5 tasks). Of the three specs that parsed as JSON, 100-doors and
10001th-prime lowered and ran identically on python3 and ooRexx (104743 for
the 10001st prime; Classic Rexx agrees on it), and Classic Rexx and Bash
refuse 100-doors loudly (list `append`). Two replies were not JSON: the
model misbalanced braces in deeply nested expressions (a free-coder concern:
feed the parse error back for a retry).

| id | layer | fault | guard |
|---|---|---|---|
| D11-01 | --validate | 100-prisoners used `preferred.data.random_permutation` and `preferred.data.random_sample`, which no registry entry defines: --validate said valid, only --compatibility said runtime_unresolved. --validate (schema plan42.validate/2) now lists `unknown_capabilities` (invalid, with near matches) and `external_calls` (names the spec calls but does not define; Python builtins lower on python3 only) | test_plan42_dev11.Validate |
| D11-02 | Bash backend | `impl_use` naming a routine was refused | test_plan42_dev11 |
| D11-03 | Bash backend | `//` and `%` cost a function call each and every variable operand two temporaries and a call: 10001th prime did not finish in 5 minutes. Python floor semantics are now inline arithmetic with a zero-divisor check, integer-only variables (a fixed point over the routine) are used in place, other variables get one inline check per statement: about 30 s | test_plan42_dev11.BashDivisionAndRoutineImplUse |

The registry has no randomness, sorting or list-search capabilities; the
Rosetta census (`unknown_capabilities`) should decide which to add first.

## 11. dev12 (19 Dec 2026)

Architecture: Tom Dyer. Merge, contract status and this section: Claude
(Opus 5.5). Merged estate checks: ChatGPT.

* Version collision. ChatGPT submitted its own plan42-alchemy dev9 at 10:15
  UTC on 18 Dec (tests PASS on Autobuild run 20261218T105833Z-f265e9598ad6);
  Claude's dev9, submitted at 10:35, was published first, so ChatGPT's
  publication failed ("destination exists"). Lesson: two chats changed one
  package without one of them owning the version sequence; the mailbox
  announcement (REQ-00012499) was not answered before both submitted. dev12
  carries ChatGPT's changes unchanged: `EXPECT PROMOTED: now RUNNING J1.P1`
  in the Grid scenario and its check in run_emulator.sh; the native test is
  named plan42-estate-native and prints the full `rexx -v`.
* Contract status. The Plan42 contract (ChatGPT, REQ-00012469) speaks of
  native, scaffold, emulated and unsupported; plan42c spoke of native,
  degraded_but_reversible, emulated and runtime_unresolved. Each
  compatibility result now also carries `contract_status` and `deliverable`:

| plan42c status | contract status | deliverable |
|---|---|---|
| native | native | yes |
| emulated (parts are embedded source) | emulated | yes |
| degraded_but_reversible (some nodes approximated) | scaffold | no |
| runtime_unresolved (refuses loudly when reached) | unsupported | no |
| any status on the Rust target, unless unresolved | scaffold | no |

Guard: test_plan42_dev11.ContractStatus.

## 12. dev14 (19 Dec 2026): the in-process generator is retired

Decision: Tom Dyer, 19 Dec 2026 ("agreed to retire the old generator"),
after dev10's conformance showed it printing wrong answers on 5 of 10 cases.
Code and this section: Claude (Opus 5.5), on ChatGPT's dev13.

| what | before | dev14 |
|---|---|---|
| `run_plan42.rex --generator rexx` | the in-process generators (ProgramSpec.cls, PyNodes.cls, RustNodes.cls) | refused: "generator REXX is retired", rc 2 |
| `plan42_bridge.py --native-generator rexx` | ran them | status `native-retired`, `no_silent_fallback`, nothing staged, previous output untouched |
| `spec/ProgramSpec.cls` | loader plus 1,300 lines of generators | loader only (run_plan42 reads the module name and main parameters from it); `GeneratorFactory` kept so runner.rex's registration still loads, and its `forLanguage` raises SYNTAX 98.900 |
| `spec/PyNodes.cls`, `spec/RustNodes.cls` | generator node trees | removed (nothing else required them) |
| ChatGPT's placeholder rule (dev7) | inline in the native route, tested through the legacy generator | `native_output_problem(text, target)`, tested directly; the native route still applies it |
| conformance route rp-python3-legacy | measured, 1 of 10 | replaced by a check that the retired route refuses |

Guards: test_plan42_native_runtime_routes (the retired route refuses and
keeps the previous output; the placeholder rule), plan42_conformance.rex
(rp-legacy must be REFUSED).

## 13. dev17 (21 Dec 2026): a C front end

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.5), on
ChatGPT's dev16. Announced on lane plan42-harvest (REQ-00013749).

`tools/c2plan42.py` (0.4) lifts C into Plan42; until now it only recovered the
spec the C backend embeds (that recovery is kept unchanged and is automatic
when the marker is present, or forced with `--recover`).

* Parser: libclang (pip `libclang`, 18.1) with the host compiler's builtin
  headers (`gcc -print-file-name=include`). Parse only. Why Python and not
  ooRexx: nothing in ooRexx parses C; py2plan42 is in Python for the same
  reason. The harvest that calls it is ooRexx.
* Operators come from libclang's operator kinds
  (clang_getCursorBinaryOperatorKind / UnaryOperatorKind). Reading tokens
  (0.2) failed inside macro expansions, where every token is the macro's
  name: 2,322 statements in the first C harvest.
* Lifted: functions (routine, with `c` return type, static, signature),
  enumerators and const globals (const), declarations (declare, array
  initialisers as list), if/else-if chains (elif), while, do-while (until
  not cond), canonical counting for loops (for_range, with step), other
  complete for loops (init + while + increment, unless a continue would skip
  the increment), `x op= e`, `x++` (assign x = x op e, as py2plan42 does),
  calls, `.` and `->` members (attribute), indexes, ternaries, numeric
  casts, library `assert(...)` (assert).
* Raw (`c.raw.NNNN`, reason in `abstract`): address-of and dereference,
  pointer arithmetic, bitwise operators, integer division and modulo (C
  truncates; Plan42's div is true division and floordiv floors), sizeof,
  switch, goto and labels, assignment inside an expression, calls through
  pointers, comma expressions.

Guard: tests/test_plan42_c_frontend.py (structure and raw reasons; the
lifted spec validates and its Python lowering computes the right answers;
recovery of an embedded spec round-trips exactly). The lifting tests skip
when libclang is absent.

## 14. dev18 (21 Dec 2026): the C front end without pip

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.5), on dev17.

dev17 told the Autobuild host to `python3 -m pip install --user libclang`.
On Tom's openSUSE machine that is refused (externally managed environment,
PEP 668). The command was not rehearsed against an openSUSE environment
before it was given; that is the cause, not the host.

* `tools/vendor/clang/`: LLVM's cindex.py, enumerations.py and __init__.py,
  unchanged from the libclang 18.1.1 wheel, with LICENSE.TXT (Apache-2.0 WITH
  LLVM-exception) and VENDORED.txt.
* `load_clang()` in c2plan42.py (0.5): the pip wheel when it is installed and
  works; otherwise the vendored bindings with the first loadable library from
  `PLAN42_LIBCLANG`, the dynamic loader (`ctypes.util.find_library`), then
  `/usr/lib64/libclang.so*` (openSUSE `libclang13`), `/lib64`,
  `/usr/lib/x86_64-linux-gnu/libclang*.so*`, `/usr/lib/llvm-*/lib`, and
  Homebrew's LLVM. A library older than LLVM 17 (no operator-kind API) is
  skipped. With none, rc 3 and a message naming the package to install and
  every file tried.
* Tested here: the wheel; a Python with no wheel and `PLAN42_LIBCLANG`; a
  Python with no wheel finding Ubuntu's libclang-18 by itself; a Python with
  no wheel finding a library at openSUSE's `/usr/lib64/libclang.so.13`. All
  four give the same Plan42.

