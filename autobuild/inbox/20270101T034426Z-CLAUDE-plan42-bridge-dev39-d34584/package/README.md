# Plan42–Alchemy bridge 0.1-dev39

Architecture: Tom Dyer. dev39: Claude (Sonnet 5.6), 1 Jan 2027. dev38 again without the 126 scratch files of a local test run (`_plan42_tmp`) that went in with it; no code changed. Use dev39.

# Plan42–Alchemy bridge 0.1-dev38

Architecture: Tom Dyer. dev38: Claude (Sonnet 5.6), 1 Jan 2027, on dev37. A `call` node that stands as a statement by itself now runs on ooRexx (and on Classic Rexx, which shares the code): once, with its result dropped. python3 already did. The node specification is unchanged at 1.15.

# Plan42–Alchemy bridge 0.1-dev37

Architecture: Tom Dyer. dev37: Claude (Sonnet 5.6), 31 Dec 2026, on dev36. Node specification 1.15 (section 20). `preferred.file.write_tsv` is `(path, rows, replace)` on python3 and ooRexx, inside the folder named by `PLAN42_FILE_ROOT`. Behaviour change: the order was `(rows, path)`, and any path was written and replaced.

# Plan42–Alchemy bridge 0.1-dev36

Architecture: Tom Dyer. dev36: Claude (Sonnet 5.6), 31 Dec 2026, on dev35. Node specification 1.14 (section 19). `preferred.file.exists` and `preferred.file.write_text` validate and run on python3 and ooRexx, inside the folder named by `PLAN42_FILE_ROOT`. A file is replaced only when the plan says so.

# Plan42–Alchemy bridge 0.1-dev35

Architecture: Tom Dyer. dev35: Claude (Sonnet 5.6), 31 Dec 2026, on dev34. Node specification 1.13 (section 18). `preferred.file.read_lines` validates and runs on python3 and ooRexx: a list of the lines of a UTF-8 file inside the folder named by `PLAN42_FILE_ROOT`.

# Plan42–Alchemy bridge 0.1-dev34

Architecture: Tom Dyer. dev34: Claude (Sonnet 5.6), 31 Dec 2026, on dev33. Node specification 1.12 (section 17). `preferred.file.read_text` validates and runs on python3 and ooRexx: the whole text of a UTF-8 file inside the folder named by `PLAN42_FILE_ROOT`, unchanged. Same folder rule and error texts as `stream_lines`.

# Plan42–Alchemy bridge 0.1-dev33

Architecture: Tom Dyer. dev33: Claude (Sonnet 5.6), 31 Dec 2026, on dev32; order of work ruled by the clarify chat (Claude, Opus 5.6). Node specification 1.11 (section 16; `docs/PLAN42_DEV33_FILES.md`). `preferred.file.stream_lines` validates and runs on python3 and ooRexx: the lines of a UTF-8 file inside the folder named by `PLAN42_FILE_ROOT`. A path that leaves the folder is refused. Behaviour change: the python3 form no longer reads any path, keeps no line ends and refuses bad UTF-8.

# Plan42–Alchemy bridge 0.1-dev32

Architecture: Tom Dyer. dev32: Claude (Opus 5.5), 25 Dec 2026, on dev31, on Tom's "Continue". c2plan42 0.16; node specification 1.10 (section 15.7; `docs/PLAN42_DEV32_CONDITIONAL.md`). `x = A ? B : C` with effects in a branch is an if statement, also inside a loop condition; `A ? B : C` as a statement is an if statement (raw "increment under ?:" 211 -> 5). BUG-058 fixed: `(void)x--;` took 2 from x. `tests/frontend/c_conditional.c` matches gcc on python3 and ooRexx.

# Plan42–Alchemy bridge 0.1-dev31

Architecture: Tom Dyer. dev31: Claude (Opus 5.5), 25 Dec 2026, on dev30, on Tom's "Continue". c2plan42 0.15; node specification 1.10 (section 15.6; `docs/PLAN42_DEV31_MEMSET.md`). `memset(&x, 0, sizeof x)` as a statement is the zero value of x's type (raw memset 98 -> 31). A `sizeof` written by a macro in another file lifts when the evaluator's value is the operand's size (raw "alignof or unresolved" 70 -> 0; libyaml's EVENT_INIT). `tests/frontend/c_memset.c` matches gcc on python3 and ooRexx.

# Plan42–Alchemy bridge 0.1-dev30

Architecture: Tom Dyer. dev30: Claude (Opus 5.5), 25 Dec 2026, on dev29, on Tom's "Continue". c2plan42 0.14; node specification 1.10 (section 15.5; `docs/PLAN42_DEV30_LOOPS.md`). Loop conditions whose effects must run on every pass and only where C runs them (`A && B`, `A ? B : 0`, the comma operator; jq's foreach macros) become tests at the top of the loop body. `(void)e` in a comma list is `e` (cJSON_Utils). A struct tag that equals an ordinary name gets `_rec` (struct n beside int n broke the python3 program). `tests/frontend/c_loops.c` matches gcc on python3 and ooRexx.

# Plan42–Alchemy bridge 0.1-dev29

Architecture: Tom Dyer. dev29: Claude (Opus 5.5), 24-25 Dec 2026, on dev28, on Tom's "Continue". c2plan42 0.13; node specification 1.10 (section 15.4; `docs/PLAN42_DEV29_EFFECTS.md`). Repaired a fault of my C front end that gave wrong results without a message: a local moved out of an expression was read by its C spelling, so an inner `x` renamed `x__2` read the outer `x` (`{ int x = 5; y = x++ + 10; }` gave 11). Assignment and `++`/`--` inside an expression to a place that is not a local scalar now lift when the place is computed without effects and no call runs beside it (`return o->v = x`, `a.next = b.prev = NULL`, `old = p->count++`). On Rexx, comparison with nil is identity. `tests/frontend/c_effects.c` matches gcc on python3 and ooRexx. C witness: no faults. The comma operator in a value (jq's foreach macros) stays raw.

# Plan42–Alchemy bridge 0.1-dev28

Architecture: Tom Dyer. dev28: Claude (Opus 5.5), 24 Dec 2026, on dev27, on Tom's "Continue". Node specification 1.10 (`spec/PLAN42_NODE_SPECIFICATION.md` section 15; `docs/PLAN42_SPEC_1_10_DEV28.md`). Six faults that gave wrong results without a message, found while making `strcmp` liftable. On Classic Rexx and ooRexx, comparisons were Rexx's, not Python's (`" a" == "a"` and `"1.0" == "1"` were true): text literals now compare strictly, and other operands through `p42_cmp`. C string literals used as pointers, and char arrays from literals, were Plan42 text: they are now char-code lists (`preferred.c.bytes`). `puts`, `fputs` and `%s` of a char array printed a pointer object: they now read text through `preferred.c.text`. A program routine named like a Rexx built-in function replaced it for the runtime: such names now get `_` added. `--compatibility` called a top-level `invoke` native: the target's own compile now decides. c2plan42 0.12 lifts `strcmp` compared with 0 and as a truth value. `tests/frontend/c_strings.c` matches gcc on python3 and ooRexx. C witness: no faults. C harvest raw share 28.2% → 27.9%.

# Plan42–Alchemy bridge 0.1-dev27

Architecture: Tom Dyer. dev27: Claude (Opus 5.5), 24 Dec 2026, on dev26. `--compatibility` now reports a spec that fails `--validate` as not deliverable (issue `invalid_spec`, status `runtime_unresolved`). dev26 judged only what the backend could carry, so a model-written spec with a wrong field was `native` while its lowering failed at run time (`docs/PLAN42_DEV27_COMPATIBILITY.md`). For the free-coder Rosetta run, which records this status beside every Haiku spec. Node specification 1.9, c2plan42 0.11 and the harvest tables are unchanged.

# Plan42–Alchemy bridge 0.1-dev26

Architecture: Tom Dyer. dev26: Claude (Opus 5.5), 24 Dec 2026, on dev25, on Tom's "continue". c2plan42 0.11; node specification 1.9 (section 14.3 gains one rule; `docs/PLAN42_DEV26_C_LITERALS.md`). Repaired a fault of my C front end that gave wrong results without a message: an integer literal that a macro in another file supplies (`N`, `INT_MAX`, `EXIT_FAILURE`) was lifted as `0`, because the front end read the literal's first token and such a literal has none. That is 10,471 of the 46,440 integer literals in the main files of the harvest's C checkouts. Integer, floating and character literals now come from libclang's evaluator, so `'\xff'` is -1 as in C. Long double literals and non-finite floats stay raw, and the front end no longer writes `NaN` or `Infinity` into JSON. C witness: no faults; C harvest raw share 28.8% → 28.2%.

# Plan42–Alchemy bridge 0.1-dev25

Architecture: Tom Dyer. dev25: Claude (Opus 5.5), 24 Dec 2026, on dev24, on Tom's "Correct. Continue" (accepting the proposed specification 1.9). Node specification 1.9 (`spec/PLAN42_NODE_SPECIFICATION.md` section 14; checks and measurements: `docs/PLAN42_SPEC_1_9_DEV25.md`). New: OUTPUT to standard error and without a line end (`stream`, `newline`), and EXIT with a status (on ooRexx raised as SYNTAX 98.900 `P42EXIT`, because EXIT in a `::routine` only returns from it). c2plan42 0.10 lifts `exit`, `putchar`, `fputc`, `putc`, `fputs`, `fprintf` to stdout or stderr, and `printf` of any line structure; `tests/frontend/c_v19.c` gives gcc's stdout, stderr and exit status on python3 and ooRexx. Repaired a fault of my C front end that gave wrong results without a message: a string literal supplied by a macro in another file was lifted as `""` (3,532 such literals in the harvest's C files, plus 1,912 `__FILE__`); literals are now read from libclang's spelling as UTF-8 bytes, and `__FILE__` and non-UTF-8 bytes stay raw. C harvest raw share 37.8% → 28.8%. C witness: no faults; Python behaviour check: 0 of 15,361 tests differ.

# Plan42–Alchemy bridge 0.1-dev24

Architecture: Tom Dyer. dev24: Claude (Opus 5.5), 24 Dec 2026, on dev23, on Tom's "continue". The C route was checked against ChatGPT's Rexxmas C corpus (208 programs with known results; oorexx_plan42_harvest 0.1-dev8, `bin/p42h_cwitness.rex`), against the program gcc builds. On dev23, the 137 defined cases had 127 faults across python3, ooRexx, Classic Rexx and C (14 silently wrong answers); on dev24 none: every target prints what gcc's program prints, or refuses. Meanings in `spec/PLAN42_NODE_SPECIFICATION.md` section 13 (no new node; the label stays 1.8); faults, measurements and the undefined-behaviour options in `docs/PLAN42_DEV24_C_ROUTE.md`. c2plan42 0.9: C truth values as int, C library calls with no Plan42 form kept raw, block-scope renaming, file-scope zero, `(*f)(x)` through a pointer to a function pointer. Backends: a C program's module variables shared with its routines (python3 `global`, Classic Rexx `expose`, ooRexx `.p42g`), ooRexx constants visible in routines, Rexx `call` without parentheses, the C target refusing what it cannot write.

# Plan42–Alchemy bridge 0.1-dev23

Architecture: Tom Dyer. dev23: Claude (Opus 5.5), 24 Dec 2026, on dev22, on Tom's "continue". Node specification 1.8 (`spec/PLAN42_NODE_SPECIFICATION.md` section 12; faults and measurements: `docs/PLAN42_SPEC_1_8_DEV23.md`). The CPython standard-library targets were checked by running CPython's own tests, with an interpreter built from the pinned commit, on their python3 lowering (oorexx_plan42_harvest 0.1-dev7). On dev22, 467 of 3,814 such tests failed on the lowering; on dev23, none, and none of the 11,547 tests of the nine third-party targets. New: `posonly` parameters, `strict` concat, `lazy` imports, and the spec's `entry`. Repaired: a class-body helper given `self`; docstrings replaced, cleaned or invented; an argparse parser put in front of `main()` and `main` run twice; a Python `main` that was never called being called on every target; `'get' + None` accepted; `/` dropped; `lazy import` made eager; parameter and return annotations dropped; `from __future__ import annotations` added to every module.

# Plan42–Alchemy bridge 0.1-dev22

Architecture: Tom Dyer. dev22: Claude (Opus 5.5), 24 Dec 2026, on dev21, on Tom's "continue". Node specification 1.7 (`spec/PLAN42_NODE_SPECIFICATION.md` section 11; faults and measurements: `docs/PLAN42_SPEC_1_7_DEV22.md`). The python3 lowering was checked by running each Python harvest target's own tests on it (oorexx_plan42_harvest 0.1-dev6, `bin/p42h_behaviour.rex`). That found eleven faults that gave wrong results without a message; all are repaired. New: `neg` and `pos`; `annotation` and `bind: false` on `declare`; `augmented` on `assign`. Repaired: `-x` lifted as `0 - x` and `+x` dropped; `x: T` written as `x: T = None`; `x += y` written as `x = x + y`; Python's `zip`, `enumerate`, `reversed` and dictionary views lifted as list functions; `raise f()` written as `raise f`; `raise E(code)` written as `raise E('code')`; class bodies reordered; a raw `elif` branch lost; `pathlib` imported into every module. On dev22 every test that passes on the source passes on the lowering, in all nine targets.

# Plan42–Alchemy bridge 0.1-dev21

Architecture: Tom Dyer. dev21: Claude (Fable 5.2) and Claude (Opus 5.5), 23 Dec 2026, on dev20, on Tom's "continue". Node specification 1.6 (`spec/PLAN42_NODE_SPECIFICATION.md` section 10; faults and measurements: `docs/PLAN42_SPEC_1_6_DEV21.md`). New: `block` and `leave` (forward goto, switch fall-through, continue in a general for loop), C unions with one live member, python3-only `yield_from`, `format_value`, `import_from`, `bytes`, `ellipsis`, and decorators. Repaired faults that gave wrong results without a message: the C front end lifted libclang's guesses after a missing header; the Python front end turned tuples and sets of constants into lists, bytes into text and dropped decorators; Classic Rexx, C and Bash wrote a variadic routine as if it took one argument. Of the 434 Python files of the harvest targets, the python3 lowering of 289 compiled on dev20 and of all 434 on dev21.

# Plan42–Alchemy bridge 0.1-dev20

Architecture: Tom Dyer. dev20: Claude (Opus 5.5), 22 Dec 2026, on dev19, on Tom's "continue". Node specification 1.5 (`spec/PLAN42_NODE_SPECIFICATION.md` section 9; faults and measurements: `docs/PLAN42_SPEC_1_5_DEV20.md`). New: `do_while`, and `until` now has one meaning on every target (it tests before the body; the Rexx targets tested after it); `alloc` and `free` complete the pointer model; `spread`, `slice_step`, `raise_value` and `param_kinds` for Python (python3 only; other targets refuse). `--validate` is schema plan42.validate/4 and rejects a spec that uses a node newer than its own `"spec"` label. c2plan42 0.7 lifts switch without fall-through, for loops with several or empty clauses, `++`/`--`/assignment inside an expression where moving them out cannot change the result, and malloc/calloc/free of typed objects. It also corrects three faults of my dev17 front end that gave wrong results without a message: do-while written as a loop that tests first, counted loops written as `for_range` when the limit could change in the body, and the loop variable left one short after the loop. Raw C source lines fall from 32.7% to 23.3% of 74,231; raw Python statements from 2,942 to 1,998. `tests/frontend/c_v15.c` (linked list, switch, every loop shape) prints the same 20 lines compiled by gcc, lowered to python3 and lowered to ooRexx.

# Plan42–Alchemy bridge 0.1-dev19

Architecture: Tom Dyer. dev19: Claude (Opus 5.5), 22 Dec 2026, on dev18, on Tom's instruction to widen the specification ("improved library, object operations, pointer ops etc"). The node specification is now 1.4 (`spec/PLAN42_NODE_SPECIFICATION.md` section 8; why and what was measured: `docs/PLAN42_SPEC_1_4_DEV19.md`). New nodes: bitwise operators with an optional fixed width, `wrap`, C truncating division and remainder; pointers as places (`addr_of`, `deref`, `ptr_offset`, `ptr_diff`), `sizeof`, struct records and value `copy`; routines as values (`func_ref`, `invoke`); object operations (`is_instance`, `has_attr`, `get_attr`, `set_attr`, `type_of`, `super_call`); `unpack` and `for_each` over several variables; and a library table of 59 functions under `preferred.string`, `preferred.list`, `preferred.dict` and `preferred.math`. python3 and ooRexx lower all of it; Classic Rexx lowers the bitwise and integer nodes; Bash, C and Rust refuse loudly. The code is in the new `tools/plan42_v14.py`; `plan42c.py` calls it. Both front ends lift the new nodes: raw fallbacks fall from 4,155 to 2,942 on the harvest's 434 Python files and from 6,776 to 4,325 on its 707 C files. `tests/frontend/c_v14.c` is the end-to-end check: the program gcc builds, its python3 lowering and its ooRexx lowering print the same lines. Faults fixed on the way: Rexx lowerings ran at 9 significant digits (now 30); `preferred.string.*` and `preferred.math.*` reported native for any name; on ooRexx `d.items()`, `xs.remove(v)`, `xs.sort()` and `self.x = v` did something else without a message. There is no specification 1.3: "1.3-candidate" is ChatGPT's ooRexx source profile, which is untouched.

# Plan42–Alchemy bridge 0.1-dev18

Architecture: Tom Dyer. dev18: Claude (Opus 5.5), 21 Dec 2026, on dev17. `tools/c2plan42.py` no longer needs `pip install libclang`, which an externally managed Python (openSUSE, PEP 668) refuses: LLVM's clang Python bindings are vendored in `tools/vendor/clang` (unchanged from the 18.1.1 wheel; Apache-2.0 WITH LLVM-exception) and load the system libclang (openSUSE `libclang13`, `/usr/lib64/libclang.so.13`; Debian and Ubuntu `libclang1` or `libclang-NN`), or the file named in `PLAN42_LIBCLANG`. The pip wheel is still used when installed. LLVM 17 or later is required. See [core fixes](docs/PLAN42_DEV9_CORE_FIXES.md), section 14.

# Plan42–Alchemy bridge 0.1-dev17

Architecture: Tom Dyer. dev17: Claude (Opus 5.5), 21 Dec 2026, on ChatGPT's dev16. `tools/c2plan42.py` is now a C front end, not only the recovery of a spec the C backend embedded (that recovery is kept, unchanged, and still automatic when the marker is present). It parses C with libclang (pip `libclang`; the host compiler's builtin headers), never compiles or runs it, and lifts functions, enums, constants, declarations, if/else-if chains, while, do-while (to `until`), for (canonical counting loops to `for_range`, others to `while` with the increment), assignments (`x op= e` and `x++` as `x = x op e`), calls, members, indexes, ternaries and numeric casts. A statement holding pointer arithmetic, a bitwise operator, integer division or modulo (C truncates; Plan42 has no such node), sizeof, `switch`, `goto`, `++` inside an expression or a call through a pointer becomes a `c.raw.NNNN` impl block with the C text and the reason, the same shape as py2plan42's Python fallbacks. See [core fixes](docs/PLAN42_DEV9_CORE_FIXES.md), section 13.

# Plan42–Alchemy bridge 0.1-dev14

Architecture: Tom Dyer. dev14: Claude (Opus 5.5), 19 Dec 2026, on ChatGPT's dev13, on Tom's decision to retire the old in-process generator. `run_plan42.rex --generator rexx` and `plan42_bridge.py --native-generator rexx` now refuse (rc 2 and status `native-retired`, previous output untouched); `spec/PyNodes.cls`, `spec/RustNodes.cls` and the generator classes in `spec/ProgramSpec.cls` are removed. `tools/plan42c.py` is the only Plan42 generator. ChatGPT's placeholder rule is kept as `native_output_problem` and tested on its own. See [core fixes](docs/PLAN42_DEV9_CORE_FIXES.md), section 12.

# Plan42–Alchemy bridge 0.1-dev12

Architecture: Tom Dyer. dev12: Claude (Opus 5.5), 19 Dec 2026, on dev11, folding in ChatGPT's own dev9 work, which passed every Autobuild test but could not be published because Claude's dev9 had taken the same version: the Grid scenario now requires promotion of J1.P1 after the simulated kill, and the native test reports the full interpreter version instead of asserting r13938 (ChatGPT). Compatibility reports now carry `contract_status` (native, scaffold, emulated, unsupported: the Plan42 contract's words) and `deliverable` (Claude). See [core fixes](docs/PLAN42_DEV9_CORE_FIXES.md), section 11.

# Plan42–Alchemy bridge 0.1-dev11

Architecture: Tom Dyer. dev11 code: Claude (Opus 5.5), 18 Dec 2026, on dev10, from the free-coder chat's first Rosetta run (Haiku 5.5 writing Plan42). `--validate` now also lists capabilities nothing defines (`unknown_capabilities`, invalid) and calls to names the spec does not define (`external_calls`, listed). Bash accepts `impl_use` naming a routine and does `//`, `%` and integer variables in place (10001th prime: from over 5 minutes to about 30 s). See [core fixes](docs/PLAN42_DEV9_CORE_FIXES.md), section 10.

# Plan42–Alchemy bridge 0.1-dev10

Architecture: Tom Dyer. dev10 code: Claude (Opus 5.5), 18 Dec 2026, on dev9. The Bash backend is rewritten and the C backend made to fail closed: neither prints a wrong answer any more on the conformance cases (Bash 3 pass, 7 loud refusals; C 2 pass, 8 loud refusals; before, Bash printed nothing with rc 0 on all of them and C printed two wrong answers). Both Rexx backends now keep Python's short-circuit `and`/`or` and lazy ternary, Python `//` and `%`, `**`, `+` on text, `print(a, b)`, and text index and slice. The conformance harness tells loud refusals apart and fails if Bash or C prints a wrong answer. See [core fixes](docs/PLAN42_DEV9_CORE_FIXES.md), section 9.

# Plan42–Alchemy bridge 0.1-dev9

Architecture: Tom Dyer. dev9 code: Claude (Opus 5.5), plan42-harvest chat, 18 Dec 2026, on top of ChatGPT's dev8. dev9 reconciles the two diverged copies of the Plan42 core (Tom's June framework directory and this package), makes `tools/plan42c.py` the one generator for every target (`run_plan42.rex --generator rexx` keeps the older in-process generators), brings in `tools/py2plan42.py` with the vocabulary plan42c already implements, fixes twenty-four faults (each with a guard), and adds `plan42c.py --validate` (node vocabulary check for model-written Plan42) and `tests/plan42_conformance.rex`, which runs every case through every route and compares output line for line. Required routes pass 9/9; Bash and C are measured and open. See [dev9 core fixes](docs/PLAN42_DEV9_CORE_FIXES.md) and node specification 1.2, section 7.

# Plan42–Alchemy bridge 0.1-dev6

Dev6 adds path-component symlink protection for generated ooRexx sources and compilation receipts, and full visible RX2CPP compiler-tree cleanliness checking before any proposed native build arguments. No execution, registry publication, or upstream repin occurs. See [dev6 documentation](docs/PLAN42_RX2CPP_DEV6_PATH_AND_TREE_INTEGRITY.md).

# Plan42 integration into Alchemy — v0.1-dev4 candidate

The source is extracted from the accepted Alchemy 65 / Plan42 dev4 candidate. The
package contains Plan42 compiler entry points, ooRexx service facade, read-only
RX2CPP native-plan and object-model inventory import, manifest and regression tests.

**Authority:** This is a development candidate. It is NOT the full modern Alchemy
source estate; its `runner.rex` belongs to the older framework65 baseline. No
live ooRexx/native/C++ execution, registry publication or class replacement
was qualified by this package.

`plan42.integration.json` is the Plan42 service descriptor, distinct from the
root `integration.json` which directs Alchemy Autobuild. The `rx2cpp.upstream.pin`
file is historical provenance; do not mistake it for current GitHub `main`.

## Qualification

Run `python3 -m unittest discover -s tests -p 'test_plan42*.py' -v`.
A test run without `rexx` only qualifies the Python bridge and mock receipt/
inventory contracts. Native RX2CPP requires a pinned checkout and differential
run against ooRexx / GCC / Clang before promotion.

See `docs/PLAN42_RX2CPP_OBJECT_MODEL_DEV4.md` and `provenance.json`.

## Dev5 (2026-10-27) — RX2CPP pinned working-tree verification

`native-plan` now verifies all seven declared RX2CPP interface Git blobs against on-disk sources, not simply `HEAD`. See [dev5 checkout integrity](docs/PLAN42_RX2CPP_DEV5_CHECKOUT_INTEGRITY.md). The observed newer main `e3d8d00` is a review candidate; the 2026-10-15 pin remains unchanged. No native compilation or automated publication occurs.

## Dev7 (2026-12-12) — estate r13938 qualification and emulator scenario

The supplied ooRexx 5.3.0 r13938 exposed an unresolved `ExternalCall` import, an ambient-interpreter route change that made Python output invalid, and native generated ooRexx placeholders that had been accepted as success. These are corrected or rejected before output publication. `tests/run_estate_qualification.sh` runs native ooRexx and Python validations. `tests/estate_emulator/run_emulator.sh` is the **separate, mandatory** Grid Emulator dev17 qualification entrypoint for Autobuild. See [dev7 estate evidence](docs/PLAN42_ESTATE_R13938_DEV7.md). No live Grid Emulator or RX2CPP native binary was run locally.

## Dev8 scenario correction

Autobuild dev7 passed Python and native ooRexx tests but failed Grid comparison (10 versus 5). The Grid repeats the job step range per partition. The probe now uses one partition with a live and backup, retaining the kill/replay test. The five-step oracle is unchanged. Grid acceptance awaits Autobuild.

## Dev13 — ooRexx source profile candidate

Adds the paired lift and compiler lowering path for the provisional
`plan42.oorexx/1` profile. See docs/PLAN42_COMPLEX_CONSTRUCTS_DEV13.md.
The source-specific profile preserves original bytes and supports edits to
recognised clauses. Unstructured spans and other targets are refused for edits
or generation as applicable. Existing Plan42 1.2 routes remain available.

Run `python3 tools/plan42_extended.py lift input.cls -o input.plan42.json`,
then `python3 tools/plan42c.py input.plan42.json --target oorexx -o output.cls`.
Full structural semantics and estate-wide qualification remain open.

## Dev15 — ooRexx loop and argument profile

The source profile now lifts and lowers controlled loops with TO, BY, FOR,
WHILE and UNTIL clauses, DO FOREVER, collection iteration, USE ARG and
USE STRICT ARG, and multiple argument parse templates. Complex default
arguments and compound parse targets remain explicit source extensions.
See docs/PLAN42_LOOP_ARGUMENT_PROFILE_DEV15.md. The source profile remains
specific to ooRexx and requires runtime qualification.

## Dev16 Grid dependency qualification

The Grid scenario now checks the pinned estate packages before launch.
See docs/PLAN42_GRID_DEPENDENCIES_DEV16.md for the isolated test setup.
