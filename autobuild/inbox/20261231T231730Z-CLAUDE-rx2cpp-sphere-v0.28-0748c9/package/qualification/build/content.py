# Content of the rx2cpp sphere v0.27 (exec'd by build.py; uses sec / row / whole / article, H, PB, BASE, SHA, AN).
# Claude (Opus 5.6), 2026-12-31 (from v0.26's). Architecture of rx2cpp: Tom Dyer.

MAIN = 'b150cf41'
MG = MERGE_GATE   # merge-gate ratios on MAIN, Debug and Release (/home/claude/cc/mg11.out), from build.py's environment
GATED = '3066ae3'
PREV = '5fc97a8'   # the previous gate (literal commits are written out where a fact belongs to one)
TRACEC = 'ee7b3c1'   # TRACE A, R, L, C: gated with fee227f, on main since cb8fbe3
RG = 'oorexx2cpp/ootest/rfe31/README.md'
H_CATCH = '## CATCH (RFE #31)'
H_R13550 = '### Update 2026-11-19 (Claude (Opus 5.5)): trunk r13550'
H_CATCHCODED = '### Update 2026-11-19, later'
H_GATE_B446 = '### Gate 2026-11-20'
H_FINALLY = '### Update 2026-11-20, evening'
H_GATE_EA5 = '### Gate 2026-11-21 (Claude (Opus 5.5)): ea5e323'
H_OPTIONS = '### Update 2026-11-21 (Claude (Opus 5.5)): ::OPTIONS'
H_GATE_E92 = '### Gate 2026-11-21 (Claude (Opus 5.5)): e92d96a'
H_R13762 = '### Update 2026-12-03'
H_GATE_DB2 = '### Gate 2026-12-04'
H_R13811 = '### Update 2026-12-05 (Claude'
H_GATE_028 = '### Gate 2026-12-05 (Claude'
H_FRULE = '### Update 2026-12-05, evening'
H_GATE_346 = '### Gate 2026-12-05, night'
H_TRAMP = '### Update 2026-12-07 (Claude'
H_GATE_52 = '### Gate 2026-12-07'
H_LOOP = '### Update 2026-12-07, night'
H_GATE_055 = '### Gate 2026-12-08'
H_R13929 = '### Update 2026-12-10 (Claude'
H_GATE_451 = '### Gate 2026-12-11 (Claude (Opus 5.5)): 451b4db'
H_ICOST = '### Update 2026-12-11 (Claude (Opus 5.5)): INTERPRET'
H_GATE_9E5 = '### Gate 2026-12-11 (Claude (Opus 5.5)): 9e52944'
H_P2217 = '### Update 2026-12-11 (Claude (Opus 5.5)): trunk r13934'
H_GATE_3A5 = '### Gate 2026-12-11 (Claude (Opus 5.5)): 3a5ee9c'
H_ICALLON = '### Update 2026-12-11 (Claude (Opus 5.5)): CALL ON set by an INTERPRET string'
H_TRACE = '### Update 2026-12-11 (Claude (Opus 5.5)): TRACE A, R, L, C'
H_GATE_591 = '### Gate 2026-12-11 (Claude (Opus 5.5)): 5918790'
H_R14150 = '### Update 2026-12-19 (Claude (Opus 5.5)): trunk r13950'
H_MOVE = '### Update 2026-12-19 (Claude (Opus 5.5)): the reference moves'
H_GATE_912 = '### Gate 2026-12-19 (Claude (Opus 5.5)): 91276c9'
H_GATE_FEE = '### Gate 2026-12-19 (Claude (Opus 5.5)): fee227f'
H_R14244 = '### Update 2026-12-22 (Claude (Opus 5.5)): trunk r14151'
H_GATE_A2 = '### Gate 2026-12-22 (Claude (Opus 5.5)): a2e20a3'
H_CLINE = '### Update 2026-12-23 (Claude (Opus 5.6)): SIGL and POSITION'
H_TB = '### Update 2026-12-23 (Claude (Opus 5.6)): source lines in compiled tracebacks'
H_GATE_TB = '### Gate 2026-12-24 (Claude (Opus 5.6)): f6ca550'
H_NM = '### Update 2026-12-24 (Claude (Opus 5.6)): NOMETHOD'
H_GATE_NM = '### Gate 2026-12-24 (Claude (Opus 5.6)): 5b459c2'
H_SPEED = '### Update 2026-12-24, night'
H_GATE_SP = '### Gate 2026-12-25 (Claude (Opus 5.6)): 75fd102'
H_HOT = '## Hot paths; DO WITH;'
H_GATE_HOT = '### Gate 2026-12-26 (Claude (Opus 5.6)): f79d9f7'
H_ROLL = '## 2026-12-26: loops of INTERPRETs'
H_COST = '## 2026-12-27: the cost of an INTERPRET'
H_LEVEL = '## 2026-12-28: an INTERPRET string and its level'
H_PROP = '## 2026-12-29: RAISE PROPAGATE and its operands'
H_CTX = '## 2026-12-30: .CONTEXT as a value'

PURPOSE = ("Let an LLM continue work on rx2cpp, the ooRexx 5.3 to C++17 compiler (architecture: Tom Dyer; coding: "
           "ChatGPT and Claude), without re-learning its rules: output byte-identical to the reference interpreter "
           "(ooRexx trunk r14482 since 2026-12-30), the interpreter's own algorithms ported rather than approximated, "
           "how to build, test and qualify it (the seven-step gate), how its runtime cooperates with the interpreter "
           "(epoch, environment symbols, security managers, conditions: CATCH / FINALLY / THROW / ::OPTIONS SYNTAX, tracing, tracebacks), "
           "what is known to differ, and the lessons that cost time.")

START_HERE = ['rx2cpp.start', 'rx2cpp.build-and-run', 'rx2cpp.qualification', 'rx2cpp.conditions']

SECTIONS = [
    {'id': 'start', 'title': 'Start / current baseline and standing rules'},
    {'id': 'operations', 'title': 'Building, running and testing'},
    {'id': 'architecture', 'title': 'Architecture: lanes, native objects, interpreter cooperation, conditions, tracing'},
    {'id': 'security', 'title': 'Security managers in compiled code'},
    {'id': 'qualification', 'title': 'Qualification, performance and known differences'},
    {'id': 'references', 'title': 'Interpreter bugs, upstream and people'},
]

ARTICLES = []

ARTICLES.append(article(
    'rx2cpp.start', 'start', 'Start here: what rx2cpp is and the rules every change keeps',
    "rx2cpp compiles ooRexx 5.3 programs, routines and classes into C++17 and builds them as native ooRexx libraries "
    "(.so) that the interpreter loads like any other package. The interpreter is the oracle: compiled output must be "
    "byte-identical to interpreted output, including error messages and the order of side effects. Since 2026-12-30 the "
    "reference interpreter is ooRexx trunk r14482 (Debug for the tests, Release as the second benchmark lane); "
    "before: r14383. Source: "
    "github.com/animatedads/oorexx, folder oorexx2cpp; work on branch wip-2026-10-29. Continuity notes: "
    "HANDOFF_2026-10-13.md. Baseline of this sphere: commit " + BASE + " on wip-2026-10-29 "
    "(the gate and merge-gate records of " + GATED + "; archive: git archive --format=zip " + BASE + " oorexx2cpp). "
    "Main is " + MAIN + ", the merge --no-ff of " + GATED + " after the full regression (146 of 146), the ooTest CATCH "
    "/ FINALLY / THROW groups, the self-build fixed point and pbench2 passed. .CONTEXT works as a "
    "value and STACKFRAMES has the compiled activations (rx2cpp.tracebacks); a compiled ::ROUTINE keeps the interpreter's "
    "NOMETHOD to itself (rx2cpp.conditions); before it, 917a1da gave RAISE PROPAGATE its operands.",
    [
        "Read HANDOFF_2026-10-13.md, at least its last sections (from '## CATCH (RFE #31)'), before changing anything.",
        "Check ooRexx trunk (git mirror) for new revisions before starting after a pause and before any interpreter "
        "ticket; a trunk change in compiled-code behaviour is ported, with a fixture, before the reference moves.",
        "Set up the reference interpreter (rx2cpp.build-and-run), g++ 13 or clang++, and the Boost headers.",
        "Reproduce the problem as a small .rex fixture; run it interpreted to get the oracle output.",
        "Fix by porting the interpreter's algorithm; add the fixture to a native/test_*.sh script.",
        "Run the affected test scripts, then the gate (rx2cpp.qualification) before merging to main.",
    ],
    [
        "Byte-identical to the reference interpreter. A difference is a bug in rx2cpp unless it is listed in "
        "rx2cpp.known-differences.",
        "Port the interpreter's own algorithm (NumberString::addSub, RexxActivation::checkFinallyExit, "
        "RexxInstructionCatch::handles, ...) step for step. Never special-case a test, never approximate.",
        "A native fast path checks its case at run time and otherwise does exactly what the interpreter would.",
        "Every fix comes with a fixture that compares compiled against interpreted output.",
        "Work happens on the wip branch; main is updated only by git merge --no-ff -F <message file> of the exact gated "
        "commit, after the whole gate passed; then the merged commit is benchmarked too.",
        "Every update credits: architecture Tom Dyer; coding ChatGPT / Claude (whoever coded it); the writer by model "
        "name; and the tools used. A model signs its own work as itself.",
        "Commands handed to Tom Dyer go on their own lines with no trailing period.",
    ],
    ['baseline', 'rules', 'oracle', 'trunk r14482', 'trunk r14383'],
    [
        span(H, 'The oracle is the ooRexx 5.3.0', 2, "The oracle is the interpreter; identical means byte-identical."),
        row(H, 'Architecture: Tom Dyer. Coding: ChatGPT / Claude.', 'Credits.'),
        sec(H, H_R14244, 'Trunk r14244 builds; what of r14151-r14244 reaches compiled code.'),
        sec(H, H_CTX, 'Gate of ' + GATED + ' against r14482, merged to main as ' + MAIN + '.'),
        sec(H, H_PROP, 'Gate of 5fc97a8 against r14383, merged to main as 917a1da.'),
        sec(H, H_LEVEL, 'Gate of 812f965 against r14383, merged to main as db5f0fc.'),
        sec(H, H_COST, 'Gate of 6a64653 against r14383, merged to main as b96f403.'),
        sec(H, H_ROLL, 'Gate of b7a5dbe against r14383, merged to main as df68a45.'),
        sec(H, H_GATE_HOT, 'Gate of f79d9f7 against r14383, merged to main as 3d7b113.'),
        sec(H, H_GATE_SP, 'Gate of 75fd102 against r14327, merged to main as f506843.'),
        sec(H, H_GATE_NM, 'Gate of 5b459c2 against r14327, merged to main as 940b575.'),
        sec(H, H_GATE_TB, 'Gate of f6ca550 against r14244, merged to main as 81849f2.'),
        sec(H, H_GATE_A2, 'Gate of a2e20a3 against r14244 and its merge to main as 93b277c.'),
        sec(H, H_GATE_FEE, 'Gate of fee227f against r14150 and its merge to main as cb8fbe3.'),
        sec(H, H_TRACE, 'TRACE A, R, L, C (' + TRACEC + '), gated with fee227f.'),
        whole('oorexx2cpp/VERSION', 'Version 0.30.18.'),
    ]))

ARTICLES.append(article(
    'rx2cpp.build-and-run', 'operations', 'Build a program, a package, or the compiler itself',
    "Requirements: ooRexx 5.3 with include/oorexxapi.h (OO_ROOT names its prefix, default /usr/local); for the tests, "
    "the reference interpreter (trunk r14482 = 83867e04, built from the GitHub mirror with cmake, Debug and Release, "
    "-DORX_BLD_LVL=14383 so that rexx -v names it); a C++17 compiler (g++ 13 by default, CXX= chooses clang++), and the Boost headers "
    "(libboost-dev). Whole program: native/compile_program.sh prog.rex outdir, then LD_LIBRARY_PATH=outdir rexx "
    "outdir/prog.rex. One class package: native/build.sh pkg.cls outdir name. The compiler compiled by itself: "
    "native/build_self.sh outdir builds outdir/librx2cppc.so and fails unless the fixed point holds; "
    "RX2CPP_COMPILER_LIB=outdir makes build.sh generate with it (use it for large programs, on a Release interpreter: pbench2 43 s, against more than an hour interpreted on Debug). Large programs are built in parts (89dda49).",
    [
        "Whole program into one library and a launcher: native/compile_program.sh prog.rex outdir",
        "Run it: LD_LIBRARY_PATH=outdir rexx outdir/prog.rex",
        "One library per required file: RX2CPP_SEPARATE_PACKAGES=1 native/compile_program.sh prog.rex outdir",
        "Keep a required package interpreted (BSF.CLS, python.cls, the ooTest framework): "
        "RX2CPP_KEEP_INTERPRETED=\"ooTest.frm ooTestShim.cls FileUtils.cls\"",
        "Keep the generated C++ for inspection: RX2CPP_KEEP_STAGE=1; per-phase timings: RX2CPP_PROGRESS=1",
        "Tests need the interpreter's library and the source root: export REXX_LIB=$OO_ROOT/lib OO_ROOT=<prefix> "
        "(from the oorexx2cpp folder)",
        "Build the compiler with itself and check the fixed point: native/build_self.sh outdir",
    ],
    [
        "A ::REQUIRES that is not compiled is loaded by the interpreter at run time; the build prints a warning.",
        "By default the program and its required files share one package; RX2CPP_SEPARATE_PACKAGES=1 gives the "
        "interpreter's visibility.",
        "Build large libraries alone on small machines (the build machine has 2 CPUs): cc1plus was OOM-killed beside "
        "other builds, and timings taken beside other jobs are worthless.",
        "A library built against one interpreter's headers must not run on an interpreter whose thread-interface table "
        "moved under the same version number (r13550 -> r13554: ThrowObject); rx_api_epoch.hpp accepts 103 to 105.",
        "The standalone tier's message texts (include/extlib_messages.inc) are generated from the reference's "
        "rexxmsg.xml: rexx tools/gen_extlib_messages.rex rexxmsg.xml include/extlib_messages.inc --check (each text "
        "equal to ERRORTEXT); regenerate when the reference moves (r14150 to r14383: 711 texts).",
        "A library is compiled with -ftls-model=local-dynamic -fno-plt (native/build.sh): someone else's thread-local variable "
        "fails to link ('unresolvable R_X86_64_DTPOFF32'); do not use std::call_once in it, use a static.",
        "A class may INHERIT any interpreter mixin: NativeInheritanceRules takes a name it does not compile as an "
        "interpreter mixin when .ENVIRONMENT holds a class of that name that is a MIXINCLASS (Class~queryMixinClass): "
        "MessageNotification, AlarmNotification, Comparator and its kinds, Orderable, CommandHandler, Singleton, the "
        "stream classes. Before fee227f it took a fixed list of seven. Fixture interpreter_mixins.rex A-D.",
    ],
    ['build', 'compile_program', 'build_self', 'environment'],
    [
        sec('oorexx2cpp/README.md', '## Getting started', 'Requirements and compile_program.sh usage.'),
        sec(H, '## rx2cpp compiles itself', 'build_self.sh, RX2CPP_COMPILER_LIB, RX2CPP_PROGRESS.'),
        sec(H, H_R13762, 'Trunk r13762 builds; interface version 105; ThrowObject.'),
        sec(H, H_R13811, 'Trunk r13811 builds; extlib_messages.inc generated.'),
        sec(H, H_R13929, 'Trunk r13929 builds; extlib_messages.inc regenerated (707 texts).'),
        sec(H, H_P2217, 'Trunk r13949 builds; no message text changed since r13929.'),
        sec(H, H_MOVE, 'Trunk r14150 builds; extlib_messages.inc regenerated (711 texts).'),
        sec(H, H_NM, 'Trunk r14327 builds (jm/build14327.sh).'),
        sec(H, H_HOT, 'The library compile flags; trunk r14383.'),
        sec(H, H_R14244, 'Trunk r14244 builds (jm/build14244.sh); no message text changed.'),
        sec(H, H_GATE_912, 'The mixin gap: FINALLY did not build.'),
        row('oorexx2cpp/native/NativeInheritanceRules.cls', '::method interpreterMixin private', 'Interpreter mixins from .ENVIRONMENT.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpreter_mixins.rex', 'Fixture: interpreter mixins, cases A-D.'),
        whole('oorexx2cpp/tools/gen_extlib_messages.rex', 'Generates the standalone message texts from rexxmsg.xml.'),
        whole('oorexx2cpp/native/compile_program.sh', 'The whole-program build.'),
    ]))

ARTICLES.append(article(
    'rx2cpp.qualification', 'qualification',
    'Qualify a change: the seven-step gate',
    "The gate, in order, on one exact commit: (1) the full regression, 146 test scripts each diffing compiled against "
    "interpreted output (tools/run_all_recording.sh, two at a time, from a snapshot, resumable on the same output "
    "folder); (2) the ooTest groups of RFE #31, interpreted and compiled side by side (ootest/rfe31/run_group.sh; on "
    + GATED + " against r14482, test/trunk's copies of 2026-12-19: CATCH 171/172, FINALLY 222/222, THROW 36/37, every failure a recorded gap); (3) the self-build fixed point (native/build_self.sh, 4 files "
    "byte-identical); (4) pbench2 on the Debug and the Release reference, dumps identical first; (5) the HANDOFF gate "
    "section and parser_bench README rows, committed; (6) git merge --no-ff -F <file> of the exact gated commit into "
    "main, push, fetch; (7) pbench2 on the merged commit and its rows. The test selector serves work in progress, "
    "never the gate.",
    [
        "Run the test scripts touched by the change first (for example native/test_program_constructs5.sh for "
        "conditions and INTERPRET).",
        "Full regression from a snapshot: copy the tree (or git worktree) at the commit, then "
        "bash tools/run_all_recording.sh SNAPSHOT OUT 2 ; run it again with the same OUT to resume after the "
        "two-hour limit (passes are kept).",
        "ooTest groups, one at a time from the snapshot: OO_ROOT=<reference> OOTEST_ROOT=<ooTest 4.2.0 folder> "
        "ootest/rfe31/run_group.sh GROUP.testGroup OUTDIR (the group files are not committed: their sha256s and the "
        "edit that makes them ::require ooTestShim.cls are in ootest/rfe31/README.md).",
        "native/build_self.sh outdir; the script fails unless the fixed point holds.",
        "pbench2 alone on the machine (no other job: 2 CPUs), Debug and Release reference, dumps compared first.",
        "Before pushing main, fetch it explicitly (git fetch origin main:refs/remotes/origin/main): other projects "
        "push to main too.",
        "After the merge, pbench2 on the merged commit; record rows in HANDOFF and ootest/parser_bench/README.md.",
    ],
    [
        "A test passes only when compiled output equals interpreted output byte for byte. A SKIP is not a PASS.",
        "Delete old output files before a comparison: a stale dump once gave a false 'DUMPS IDENTICAL'.",
        "Gates qualify the commit they ran on; a merge commit needs its own benchmark.",
        "A run stopped by the two-hour job limit or a shut-down environment is resumed on the same OUT, not restarted: "
        + "b7a5dbe's regression ran in two sittings, 75fd102's in two, f79d9f7's in one, 5b459c2's in three, f6ca550's in two (62, then the rest), as did a2e20a3's (7) and "
        "fee227f's (93).",
        "On an unsteady machine (the same build 36 to 46 s) count instructions instead of seconds: valgrind "
        "--tool=callgrind on one pbench2 pass of main's build and of the new one; f6ca550 +0.7%.",
        "A background job dies with the session's environment: wait for it in the same turn (a bounded wait loop, "
        "matching '^bash SCRIPT': pgrep -f SCRIPT alone matches the waiter itself) rather than ending the turn.",
        "When every time of a sitting moves together (the 5918790 gate: both pbench2 lanes and the library build "
        "20-30% slower; the 91276c9 gate: the Debug compiled lane 3.31x; the a2e20a3 gate: 3.44x), run the previous "
        "gate's build beside the new one before blaming the change: alternated, the builds ran at the same speed.",
        "Run gates from real paths, never through a symbolic link: native/build_self.sh run through /tmp/cc (a link to "
        "/home/claude/cc) failed, 'duplicate class RXNATIVEINTERPRETEDTABLE', because combine_package.rex saw one file "
        "under two spellings; from the real path it passed.",
        "New test copies are a gate input: get them before the gate and record their sha256s (ootest/rfe31/README.md). "
        "test/trunk's CATCH (172) and FINALLY (222) found two gaps old copies did not (an interpreter mixin, RAISE HALT "
        "in INTERPRET), fixed in fee227f.",
        "ooTest counts errors apart from failures: read the Errors line too (TEST_TRACE_PAUSE_AT_CATCH is an error). The "
        "merge message of df68a45 says CATCH 172/172 because only the Failures line was read; it is 171/172.",
        "Count failures by name, not only by total: FINALLY stayed 186/204 while four of its failures had changed to "
        "a new defect (44.1), found only by reading the reasons (fixed in db29905).",
        "Never edit the tree a test or build runs from: a group run compiled from the working tree failed when the "
        "tree was edited under it. Run from a snapshot.",
        "Compare benchmark ratios within one run: container spread moved an unchanged interpreter's lane by 20%.",
    ],
    ['regression', 'gate', 'fixed point', 'ooTest', 'CATCH', 'FINALLY', 'THROW', 'benchmark', 'run_group'],
    [
        sec(H, H_CTX, 'Gate of ' + GATED + ': regression, ooTest groups, fixed point, pbench2.'),
        sec(H, H_PROP, 'Gate of 5fc97a8: regression, ooTest groups, fixed point, pbench2.'),
        sec(H, H_LEVEL, 'Gate of 812f965: regression, ooTest groups, fixed point, pbench2.'),
        sec(H, H_COST, 'Gate of 6a64653: regression, ooTest groups, fixed point, pbench2.'),
        sec(H, H_ROLL, 'Gate of b7a5dbe: regression, ooTest groups, fixed point, pbench2.'),
        sec(H, H_GATE_HOT, 'Gate of f79d9f7: regression, ooTest groups, fixed point, pbench2.'),
        sec(H, H_GATE_SP, 'Gate of 75fd102: regression, ooTest groups, fixed point, pbench2.'),
        sec(H, H_GATE_NM, 'Gate of 5b459c2: regression, ooTest groups, fixed point, pbench2.'),
        sec(H, H_GATE_TB, 'Gate of f6ca550: regression, ooTest groups, fixed point, pbench2, instruction counts.'),
        sec(H, H_GATE_A2, 'Gate of a2e20a3: regression, ooTest groups, fixed point, pbench2, the control run, the merge gate.'),
        sec(H, H_GATE_FEE, 'Gate of fee227f: regression, ooTest groups, fixed point, pbench2, the merge gate.'),
        sec(H, H_GATE_912, 'Gate of 91276c9: the symlink failure, the slow lane and its control run, the new group copies.'),
        sec(H, H_GATE_591, 'Gate of 5918790: regression, fixed point, pbench2, the control run, the merge gate.'),
        sec(H, H_ICALLON, 'Focused scripts and ooTest groups of 5918790 against r13949.'),
        sec(H, H_GATE_3A5, 'Gate of 3a5ee9c: regression, fixed point, pbench2.'),
        sec(H, H_P2217, 'Focused scripts and ooTest groups of 3a5ee9c against r13949.'),
        sec(H, H_GATE_9E5, 'Gate of 9e52944: regression, fixed point, pbench2.'),
        sec(H, H_GATE_451, 'Gate of 451b4db: focused scripts, ooTest groups, regression, fixed point, pbench2.'),
        sec(H, H_GATE_055, 'Previous gate (055329a, r13811), with a leak check.'),
        sec(H, H_GATE_52, 'Gate of 52a4d5e, the same procedure.'),
        whole('oorexx2cpp/ootest/rfe31/run_group.sh', 'The ooTest group runner: interpreted and compiled, failures by name.'),
        whole(RG, 'Group file sha256s, the shim, results per gate.'),
        whole('oorexx2cpp/tools/run_all_recording.sh', 'Resumable full regression, N at a time.'),
        whole('oorexx2cpp/native/build_self.sh', 'The fixed-point script.'),
        sec(PB, '## Results', 'pbench2 rows, one per gate and merge gate.'),
    ]))

ARTICLES.append(article(
    'rx2cpp.conditions', 'architecture',
    'Conditions in compiled code: CATCH, FINALLY, THROW, ::OPTIONS SYNTAX, INTERPRET traps and labels, RAISE HALT',
    "RFE #31 (trunk r13514 onwards) added block CATCH and FINALLY clauses and the THROW instruction; rx2cpp compiles "
    "all three, as well as ::OPTIONS condition SYNTAX, INTERPRET (a trampoline helper with the interpreter's own "
    "activation shape: EXIT, RETURN and RAISE in the string, its traps and CALL ON handlers, CALL and SIGNAL to the "
    "method's labels, a CALL ON it sets kept afterwards), and an untrapped RAISE HALT / NOMETHOD becoming its error where it "
    "is raised (#2202, r13762), also from an INTERPRET string. Each is a port of the interpreter's own "
    "code (RexxInstructionCatch, RexxActivation::checkFinallyExit / finallyBeforeTrap / trapOn / trapOff / "
    "raiseBecomesError, Activity::checkConditionSyntaxOptions). The mechanics, one per entry, are under invariants; "
    "the gaps still open are the first invariant. Acceptance is Josep Maria Blasco's ooTest groups compiled against "
    "the reference (CATCH 171/172, FINALLY 222/222, THROW 36/37 on " + GATED + ", r14482) plus the program_constructs "
    "fixtures.",
    [
        "To port a trunk change in condition handling: read the trunk commit, find the RexxActivation / Activity "
        "function it changes, port it step for step, write a fixture run against the trunk build, add it to "
        "native/test_program_constructs5.sh.",
        "Run the CATCH, FINALLY and THROW ooTest groups compiled after any change here; read every failure's reason.",
    ],
    [
        "Gaps recorded, not fixed: interactive TRACE ?R "
        "(98.900; CATCH TEST_TRACE_PAUSE_AT_CATCH); an "
        "interpreter caller's traps are not visible to rx::raiseBecomesError; with an interpreter without FINALLY "
        "(before r13519) the INTERPRET helper is one activation and takes an EXIT in the string for a RETURN; in an "
        "internal routine, a SIGNAL OFF SYNTAX in the string lets an ordinary error through as the raiseExit form; a "
        "level with a CATCH clause and a trap path gets two blocks round the string, so a traced command of the string "
        "at an indentation below two shows one level too deep.",
        "A RETURN or EXIT without a value comes back from rx::interpretInActivation as rx::noResult(), which marks the "
        "thread: code that drops such a value must clear the mark (rx::noResultPending() = false), or a later internal "
        "call reports 44.1.",
        "CATCH: rules/CatchClauses.cls opens and closes the clauses around DO / LOOP / SELECT; rx::CatchBlock and "
        "MethodTraps (include/rx_object_bridge.hpp) port RexxInstructionCatch::handles / sameCode / errorNumber and "
        "findCatch: a CATCH wins over SIGNAL ON / CALL ON of the same activation; an internal routine's own trap wins "
        "over its caller's CATCH, an inherited one does not.",
        "FINALLY: the clause is a lambda emitted before its block; rx::FinallyClause runs it once on every way out "
        "(end, condition, RETURN, EXIT, LEAVE / ITERATE out, SIGNAL); rules checked at translation (99.951, 99.952) "
        "and at run time (98.953).",
        "THROW: rules/StmtThrow.cls; the interpreter makes the condition object (THROWN, PROPAGATED), compiled code "
        "carries it as rx::ThrownCondition; leaving compiled code it goes through ThrowObject (interface 105, r13554).",
        "::OPTIONS NOVALUE / ERROR / FAILURE / LOSTDIGITS / NOSTRING / NOTREADY / ALL SYNTAX or CONDITION: "
        "native/NativePackageOptions.cls; rx::optionSyntax decides as Activity::checkConditionSyntaxOptions.",
        "INTERPRET is a trampoline (451b4db): the helper's main level calls RX2CPP_BODY as a function, and BODY "
        "carries the compiled level's variables, NUMERIC settings and traps and INTERPRETs the string as data (never "
        "pasted). The interpreter then tells the doors apart itself: the string ends (BODY's marked array), RETURN (the "
        "main level's mark), EXIT (no mark: rx::InterpretExit, StmtExit's code at the INTERPRET), RAISE without RETURN "
        "(raiseExit: the condition reaches rx2cpp_interpret, RaiseToCaller exit form), RAISE ... RETURN (BODY's traps, "
        "which are the level's). The variables at the door are taken by the main level's FINALLY clause; RESULT and "
        "SIGL come back as the string left them. A CALL ON trap of the level takes a condition at the string's own "
        "clause boundary (RX2CPP_ICALL '01'x runs _rxCallOn). Prototype in plain ooRexx first: tramp/proto2.rex.",
        "INTERPRET's cost (451b4db, then 9e52944): the key is the thread's and the depth's "
        "(RX2CPP.INTERPRET.<thread>.<depth>) and every interpreter object an API call returns is released when "
        "interpretInActivation returns (LocalRefs); since 9e52944 only the variables the string can name go in and "
        "come back (interpretUsedSymbols: all of them when it can reach others - CALL, SIGNAL, INTERPRET, DROP, EXPOSE, "
        "PROCEDURE, GUARD, .CONTEXT, VALUE / SYMBOL / VAR, a function that is not a safe built-in, a label - or when a "
        "CALL ON trap runs compiled code at the clause boundary), one .local entry per INTERPRET (the box, an Array(11) "
        "the helper's main level gets as its last argument), ADDRESS and TRACE kept only when the string changed one, "
        "and the helper text built only for a new signature of what it is made from (at most 512 per thread; "
        "RX2CPP_INTERPRET_CHECK=1 rebuilds it every time and aborts on a difference). 549k -> 211k instructions per "
        "INTERPRET; a loop of them is rolled since b7a5dbe (rx2cpp.performance). Measure with ootest/interpret_bench.rex (one loop with 40 "
        "variables): the time per INTERPRET must not grow with n.",
        "INTERPRET traps: SIGNAL ON / OFF and CALL OFF in "
        "it change the activation's traps afterwards (rx::interpretTrapClauses, rx::applyInterpretTraps, label table "
        "rx::InterpretLabels). In a FINALLY clause (3463038) the string runs in a FINALLY clause of the helper, so "
        "the interpreter's own run-time rule names what would leave it (98.953 EXIT, RAISE, RETURN, SIGNAL); the "
        "helper catches the 98.953 at once and compiled code raises it with the clause's line.",
        "CALL ON in an INTERPRET string (5918790): it is the trap of the activation the string runs in "
        "(RexxActivation::trapOn), so it stays after the string like SIGNAL ON / OFF and CALL OFF. Every method or "
        "routine with an INTERPRET clause dispatches CALL ON handlers (RxStream~methodBodyCallOn); a handler that is a "
        "label of the method runs as that internal routine (MethodTraps::setCall), any other name as CALL name does "
        "(MethodTraps::setCallNamed, label -1: a ::ROUTINE of the package compiled, anything else through the "
        "interpreter). A handler a trap of the string calls inside the string gets the condition object through "
        "RX2CPP_ICALL (MethodTraps::Handing, with its INSTRUCTION). Before 5918790 it was dropped: the handler "
        "slots were made at translation.",
        "An EXIT, RAISE ... EXIT or end of the code of an internal routine while a FINALLY clause of its caller runs "
        "(up to the top-level call) is 98.953 raised in the routine, where its inherited trap takes it "
        "(ActivationScope::finallyRunning, rx::finallyBodyCheck). A condition the method traps that crosses "
        "RX2CPP_ICALL back into an INTERPRET string is raised again as itself (raiseCarriedIn).",
        "INTERPRET labels (451b4db): every label of the method becomes a stub label of the helper's code calling "
        "RX2CPP_ICALL (rx::interpretCallback). From a CALL or function call (INTERNALCALL frame: item 2 of "
        ".context~stackFrames, item 1 is ICALL's own) the compiled internal routine runs through rx::InterpretCall with "
        "the string's variables, NUMERIC settings and arguments; reached by SIGNAL, the helper ends and C++ throws "
        "SignalJump. An INTERPRET makes every label of its method callable (the _rxBody form).",
        "An internal routine that runs off the end of the code ends the program or method, as EXIT (exitFrom); RAISE "
        "PROPAGATE with no active condition is 98.918; only a RAISE ... EXIT written (RaiseToCaller::exitKeyword), not "
        "every RAISE without RETURN, is 98.953 RAISE when it leaves a FINALLY clause.",
        "RAISE HALT / NOMETHOD untrapped becomes its error where it is raised, with the blocks still active "
        "(rx::raiseBecomesError, bug #2202, r13762). In an INTERPRET string the string runs in the activation, so a "
        "RAISE without RETURN that nobody traps becomes that activation's error, where a CATCH SYNTAX round the "
        "INTERPRET takes it: interpretInActivation calls rx::raiseBecomesError before it throws the RaiseToCaller on "
        "(since fee227f; before, the error was made in the caller). Fixture interpret_raise_halt.rex A-F.",
        "Error 11.1 (Activity::checkStackSpace): each compiled internal call checks the C stack first "
        "(rx::checkStackSpace: the thread's stack base, pthread_getattr_np, plus errorRecoveryStack, 64 KiB), as "
        "RexxInstructionCall::execute; before a2e20a3 a deep recursion overflowed it (SIGSEGV). A compiled level "
        "takes more C stack (about four C++ frames), so 11.1 comes at a lower depth than interpreted; calls between "
        "compiled methods and routines that bypass the interpreter are not checked yet. Fixture trunk_r14244.rex H.",
        "NOMETHOD (RexxObject::processUnknown): a message nobody understands is the condition of the activation that sent "
        "it when that traps it, else 97.1 (97.2: private). rx::raiseNoMethod asks after the failed send: the error's "
        "ADDITIONAL names this message and the object has no such method; a helper then sends it from .Object on, so "
        "nothing runs, and traps it. The runtime's own MAKESTRING is not one (rx::AskingString).",
        "State an INTERPRET string shares with its level (b7a5dbe): TIME, DATE, RANDOM and the stream functions in a string are "
        "called as RX2CPP_0_name / RX2CPP_1_name (rx::interpretStateCalls) and work on the level's stream table, clock and "
        "seed; compiledTraceback takes the prefix off. Before, LINEIN in a string read line 1 at every INTERPRET. A helper "
        "routine's name begins with RX2CPP_ : .ROUTINES hides only those.",
        "A string's level (812f965): CONDITION, SOURCELINE and .CONTEXT~NAME, ~PACKAGE, ~EXECUTABLE, ~CONDITION in a string answer for "
        "the level (rx::InterpretSite, written by HybridInterpret.cls; RX2CPP_1_...). Since 3066ae3 .CONTEXT as a value too.",
        "RAISE PROPAGATE (5fc97a8, MethodTraps::propagate): the same condition object goes on with the entries replaced. The interpreter "
        "raises a copy of an object given to RaiseConditionObject: know it again by its TRACEBACK list, not its address.",
        "A method that raises to its caller, called from interpreted code (5fc97a8): native method under the public name, the "
        "interpreted frame RX2CPP_F_, native entry RX2CPP_M_. The frame stops the interpreter's own conditions (a native method "
        "has no Rexx activation); rx2cpp::raiseThrough raises the method's in front of it.",
        "A ::ROUTINE that interpreted code calls has that frame since 3066ae3 (RX2CPP_FRAME, RX2CPP_ENTER, rx2cpp_routine_entry), when "
        "its code can reach the interpreter (needsRexxFrame): 1.1 to 3.4 microseconds a call; compiled callers do not pay.",
        "A CALL ON handler's RAISE ... RETURN returns from the handler; a clause boundary handles only the conditions queued when it began.",
        "Traps and strings (812f965): the traps a string sets go to the level when it calls a routine (applyStringTraps) and when it "
        "ends; a stub label turns its own copies off before RX2CPP_ICALL, since the interpreter gives a condition to the nearest "
        "Rexx activation; a SIGNAL that reached a stub is known by the type of the third stack frame, never by a name.",
        "Plain strings (6a64653, rx::interpretPlain says which) take a short way: one routine, RX2CPP_PLAIN at both ends; a new "
        "kind of clause goes there only when it can neither leave the level, nor change its settings, nor run a command.",
        "Exposed variables of a string and of the methods it calls are one (rx::InterpretShared): references of the helper, "
        "copied by InterpretShare at every native entry; a new kind of entry needs one after its rxobj::Scope.",
        "rx::LazyCondition: raised.object is a recipe until sendMessage or asEnv makes the condition object. What a trap or "
        "CATCH clause sets in it (INSTRUCTION, PROPAGATED) goes through taken(); entries known before go through conditionEntry.",
        "NOSTRING of an object given to a built-in function: rx::trappedBif runs the interpreter's own built-in in a routine "
        "that traps it, only while the activation takes NOSTRING, so the order of the arguments is the built-in's. A stem's "
        "|| and blank ask the stem for its string (rx::requestString); object tails too.",
        "FORWARD without CONTINUE: its activation is not there for conditions (isForwarded). rx::Forwarding asks its "
        "caller's traps and lets an error pass its own SIGNAL ON and CATCH.",
        "Messages that take the sender's NUMERIC settings read rx::currentNumeric: a PROCEDURE routine sets its own.",
        "RAISE PROPAGATE in an internal routine leaves the whole method or program: no trap or CATCH clause of the code "
        "that called the routine takes it (SyntaxCondition::leaving, since f6ca550).",
        "SIGL and POSITION are those of the clause executing: END (or the CATCH / FINALLY a body runs into, or the "
        "ITERATE) for a loop's later tests, the WHEN, the END for 7.3 (RxHybridCompiler~clauseLineCode, clause_line.rex).",
        "RAISE SYNTAX without RETURN in an internal routine (raiseExit) passes the routine's own traps and CATCH "
        "clauses (SyntaxCondition::skipInternalTraps; CatchBlock::take skips it too), runs their FINALLY clauses and "
        "is raised at the level that called it; its POSITION is the RAISE's line (SyntaxCondition::line), not the "
        "CALL's.",
        "Pending CALL ON handlers run in ANSI order (#2212, r13929): MethodTraps::orderTraps at the start of "
        "_rxCallOn puts HALT, FAILURE, ERROR, NOTREADY first, then the others as raised; a SIGNAL ON trap of the same "
        "clause goes first; an EXIT in a handler ends the program.",
        "Pending CALL ON handlers and FINALLY (#2217, r13934, ported in 3a5ee9c): an EXIT in a handler drops "
        "the other pending handlers, also when the EXIT runs FINALLY clauses first (the emitted _rxCallOn catches "
        "rx::MethodExit, MethodTraps::discardTraps, rethrows); a SIGNAL ON trap that starts FINALLY clauses holds the "
        "pending handlers (MethodTraps::holdTraps in beforeFinally) until the jump reaches its label (mergeHeldTraps "
        "in fire), so they run at the end of the first clause there; a new ERROR or FAILURE for a handler already "
        "waiting, queued or held, is ignored (MethodTraps::errorPending / enqueue, RexxActivation::isErrorPending; "
        "compiled code called it twice before 3a5ee9c).",
        "ADDRESS (both environments) and TRACE go into an INTERPRET string by the prelude and come back at every door "
        "BODY is left by (#2215, r13929, and wider: before, never at all): BODY's outermost block has a FINALLY clause "
        "that keeps them in .local[key.T], the SIGNAL ON handler (rx2cppTrapped) keeps them again after "
        "finallyBeforeTrap, and compiled code applies the last kept (finallyLeft).",
        "RC and SIGL on an INTERPRET path that a trap or CATCH clause of BODY took (451b4db): a FINALLY clause "
        "round the INTERPRET (it runs before a trap or CATCH sets them: RexxActivation::finallyBeforeTrap) keeps "
        "SYMBOL() and the value of each in .local[key.P]; the level gets those, not the trap's. In an internal "
        "routine BODY takes an ordinary error by a SIGNAL ON SYNTAX trap, not a CATCH block, because every block "
        "round the string adds one to the trace indentation of its clauses (command_trace).",
    ],
    ['CATCH', 'FINALLY', 'THROW', 'RFE 31', '::OPTIONS', 'INTERPRET', 'traps', 'labels', '2202', 'noResult',
     'raiseExit', '2212', '2215', '2217', 'interpretUsedSymbols', 'signature', 'CALL ON'],
    [
        sec(H, H_CATCH, 'What CATCH must do, from the trunk tests.'),
        sec(H, H_R13550, 'CATCH design.'),
        sec(H, H_CATCHCODED, 'CATCH coded: rules, CatchBlock, MethodTraps; open items.'),
        sec(H, H_FINALLY, 'FINALLY and THROW coded; rules; acceptance.'),
        sec(H, H_OPTIONS, '::OPTIONS condition SYNTAX compiled.'),
        sec(H, H_R13762, 'ThrowObject, FR #892, #1743, #2202, INTERPRET traps.'),
        sec(H, H_R13811, 'INTERPRET calls and SIGNALs the labels; implicit EXIT; 98.918; FINALLY RAISE EXIT.'),
        sec(H, H_FRULE, 'The FINALLY rule for INTERPRET strings and internal routines; ICALL conditions.'),
        sec(H, H_TRAMP, 'The trampoline helper, CALL ON at the clause boundary, the command trace.'),
        sec(H, H_LOOP, 'INTERPRET in a loop: kept translations, released references.'),
        sec(H, H_R13929, 'raiseExit past internal routines; #2212 order; #2215 ADDRESS / TRACE; RC and SIGL; the internal trap.'),
        sec(H, H_ICOST, "INTERPRET's cost: the variables the string names, the box, the signature cache."),
        sec(H, H_P2217, '#2217 ported: discardTraps, holdTraps / mergeHeldTraps, isErrorPending.'),
        sec(H, H_ICALLON, 'CALL ON set by an INTERPRET string kept afterwards; the handler kinds; the condition handed in.'),
        sec(H, H_GATE_912, 'RAISE HALT in an INTERPRET string: the error made in the activation (fixed in fee227f).'),
        sec(H, H_NM, 'NOMETHOD, FORWARD, NOSTRING in CATCH, NUMERIC in PROCEDURE routines.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'inline void raiseNoMethod(', 'rx::raiseNoMethod.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/nomethod.rex', 'Fixture: NOMETHOD, cases 1-45.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/nostring.rex', 'Fixture: NOSTRING.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/nostring_bif_order.rex', 'Fixture: NOSTRING of built-in arguments, in order.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'inline std::optional<Value> trappedBif(', 'rx::trappedBif.'),
        sec(H, H_CTX, 'The frame of a compiled routine.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/routine_from_string.rex', 'Fixture: compiled routines called from a string.'),
        sec(H, H_PROP, 'RAISE PROPAGATE, raising to an interpreted caller, CALL ON handlers.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/raise_propagate.rex', 'Fixture: RAISE PROPAGATE with every operand, to compiled and interpreted callers.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/raise_through_string.rex', 'Fixture: routines, class methods and setters that raise, called from a string.'),
        sec(H, H_LEVEL, 'Conditions, traps, .CONTEXT and SOURCELINE of a string.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_second_condition.rex', 'Fixture: a second condition while a trap runs, under INTERPRET.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_level.rex', 'Fixture: .CONTEXT, SOURCELINE and traps of a string.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_condition.rex', 'Fixture: CONDITION in a string.'),
        whole('oorexx2cpp/native/fixtures/raise_operands.rex', 'RAISE and THROW operands, accepted and rejected.'),
        sec(H, H_COST, 'Plain strings, shared variables, SELF, trap clauses, late condition objects.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_shared.rex', 'Fixture: exposed variables shared with an INTERPRET string.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_plain.rex', 'Fixture: plain strings and those that only look plain.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/condition_late.rex', 'Fixture: condition objects made when asked for.'),
        whole('oorexx2cpp/native/test_program_constructs8.sh', 'Script running the condition and uncaught-error fixtures.'),
        sec(H, H_ROLL, "What an INTERPRET string shares with its level; tracebacks of trapped errors in a string."),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_state.rex', 'Fixture: streams, clock and seed in INTERPRET strings.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_loop_ways.rex', 'Fixture: the ways a string leaves a rolled loop, one a run.'),
        whole('oorexx2cpp/native/test_program_constructs7.sh', 'Script running the INTERPRET loop, state and traceback fixtures.'),
        whole('oorexx2cpp/native/test_program_constructs6.sh', 'Script running the r14383, NOSTRING, DO WITH and DO OVER fixtures.'),
        sec(H, H_R14244, 'The deep-recursion crash found by case E; rx::checkStackSpace.'),
        row('oorexx2cpp/include/minirexx_runtime.hpp', 'inline void checkStackSpace() {', 'rx::checkStackSpace.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/trunk_r14244.rex', 'Fixture: trunk r14151-r14244 and 11.1, cases A-H.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_raise_halt.rex', 'Fixture: RAISE HALT / NOMETHOD in INTERPRET, cases A-F.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_call_on_set.rex', 'Fixture: CALL ON set by a string, cases A-M.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'void setCallNamed(const char *c, const std::string &name) {', 'MethodTraps::setCallNamed.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'struct Handing {', 'MethodTraps::Handing: the condition handed to RX2CPP_ICALL.'),
        row('oorexx2cpp/core/RxStream.cls', '::method methodBodyCallOn', 'RxStream~methodBodyCallOn.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/call_on_finally.rex', 'Fixture: #2217 and isErrorPending, cases A-I.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'void holdTraps() {', 'MethodTraps::holdTraps.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'bool errorPending(int use, const std::string &c) const {', 'MethodTraps::errorPending.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/raise_exit_syntax.rex', 'Fixture: raiseExit, cases A-J.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/call_on_order.rex', 'Fixture: #2212, cases A-C.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_settings.rex', 'Fixture: #2215, cases A-H.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_trap_rc.rex', 'Fixture: RC and SIGL, cases A-D.'),
        whole('oorexx2cpp/ootest/interpret_bench.rex', 'The INTERPRET cost benchmark (three loops).'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_used.rex', 'Fixture: the variables a string names, cases A-K.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_doors.rex', 'Fixture: the doors, cases A-R.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_call_on.rex', 'Fixture: CALL ON, cases A-E.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_finally_rule.rex', 'Fixture, cases A-P.'),
        whole('oorexx2cpp/rules/CatchClauses.cls', 'CATCH clause rules.'),
        whole('oorexx2cpp/rules/StmtThrow.cls', 'THROW instruction rule.'),
        whole('oorexx2cpp/native/NativePackageOptions.cls', '::OPTIONS condition policies.'),
        whole('oorexx2cpp/hybrid/rules/HybridInterpret.cls', 'INTERPRET emission: label table, FINALLY exit, no-result mark.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'struct CatchBlock {', 'rx::CatchBlock.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'template <class Code> struct FinallyClause {', 'rx::FinallyClause.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'inline void raiseBecomesError(RaiseToCaller &r) {', 'rx::raiseBecomesError (#2202).'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'struct InterpretFrame {', 'rx::InterpretFrame: one per INTERPRET that can call labels.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'interpretUsedSymbols(std::string_view', 'rx::interpretUsedSymbols: the symbols a string can name.'),
        row('oorexx2cpp/include/minirexx_runtime.hpp', 'inline Value noResult() {', 'rx::noResult marks the thread.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/finally_interpret_return.rex', 'Fixture for the 44.1 fix.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_traps.rex', 'Fixture for INTERPRET traps.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/raise_halt_error.rex', 'Fixture for #2202, cases A-J.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/interpret_calls.rex', 'Fixture for INTERPRET labels, cases A-I.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/internal_offend.rex', 'Fixture for the implicit EXIT, cases A-D.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/raise_propagate_none.rex', 'Fixture for 98.918.'),
        whole('oorexx2cpp/native/test_program_constructs5.sh', 'Script running the ::OPTIONS, r13762, r13811, r13929, r13934, r14150-gate, r14244 and r14327 fixtures.'),
    ]))

ARTICLES.append(article(
    'rx2cpp.tracing', 'architecture',
    'TRACE A, R, L and C in compiled code',
    "Since " + TRACEC + " (gated with fee227f against trunk r14150, on main since cb8fbe3; before, any TRACE "
    "setting other than O, N, F or E was refused with 98.900): compiled code traces its own clauses "
    "and results under TRACE A, R, L and C, ported from trunk r13949 (RexxActivation::traceClause, traceValue, "
    "traceTaggedValue, traceEntryOrExit, processTraceInfo; the trace points of each instruction). A method or routine "
    "whose source can turn tracing on (RxStream~methodBodyTrace) compiles as a traced body: native registers off, "
    "rx::traceClause before each clause, the instruction rules adding rx::traceResult / tracedResult / tracedKeyword "
    "where the interpreter traces. Every other body compiles as before. Trace lines go out as TraceObjects through "
    ".TraceObject~notify and the .TRACEOUTPUT target's LINEOUT (bridge traceLineOut). Fixture trace_results.rex A-M "
    "is identical to r13949, r14150 and r14244; gate of fee227f: regression 141/141, CATCH 170/172 "
    "(TEST_TRACE_PAUSE_AT_CATCH needs interactive ?R), pbench2 dumps identical (4.30x Debug, 1.71x Release).",
    [
        "Before changing a trace point, read the interpreter's: the instruction's execute method in trunk "
        "(interpreter/instructions/*.cpp) and RexxActivation's trace functions; trace exactly where it traces, with "
        "the same prefix (*-*, >>>, >K>, +++, >I>, <I<).",
        "Add a case to native/fixtures/program_constructs/trace_results.rex and compare with the reference "
        "(native/test_program_constructs5.sh).",
        "Gate a change here as any change (rx2cpp.qualification) before it goes to main.",
    ],
    [
        "Indentation is kept at run time in a traced body, as RexxActivation keeps settings.traceIndent: THEN / ELSE "
        "indent twice and unindent twice (only above 1); a simple DO indents and its END unindents (not below 0); a "
        "block (loop, SELECT, labeled DO, a block with CATCH or FINALLY) keeps its own indentation (_rxTI) and sets it "
        "back at its END, on ITERATE and each later pass, and when it is left.",
        "A loop that ends by its own test after a second pass leaves the indentation one less "
        "(RexxInstructionBaseLoop::endLoop unindents again after popBlockInstruction set the block's back): this looks "
        "like an interpreter bug, still so in r14244; compiled code follows it (fixture cases L and M) until trunk "
        "fixes it, then the fix is ported with a fixture.",
        ">I> / <I<: a method or routine whose first instruction (after EXPOSE) turns A, I, L or R on gets the entry "
        "and exit lines (rx::InvocationTrace: selector, the class's declared id as scope, the package's name).",
        "Commands under C, A and R: the clause is traced before the command is evaluated (rx::traceCommand), then its "
        "value and a non-zero RC (+++); the command helper always gets TRACE O.",
        "Refused when they run (98.900 with a message), never traced otherwise: TRACE I; interactive debugging (?); "
        "INTERPRET while A, C, I, L or R is in effect, or of a string that can turn it on (interpretCanTrace: the "
        "interpreter would trace the helper's own clauses); FORWARD and ADDRESS ... WITH while R is in effect. "
        "::OPTIONS TRACE stays refused at translation.",
        "Known difference: a TraceObject from compiled code has INVOCATION 0 and STACKFRAME .nil (options S and F of "
        "TraceObject show them).",
    ],
    ['TRACE', 'trace', 'TraceObject', 'TRACEOUTPUT', 'traceIndent', 'endLoop', 'trace indentation'],
    [
        sec(H, H_TRACE, 'TRACE A, R, L, C: design, indentation, refusals, the interpreter quirk, focused results.'),
        sec(H, H_GATE_FEE, 'Gated with fee227f against r14150; merged to main as cb8fbe3.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/trace_results.rex', 'Fixture: cases A-M, identical to r13949, r14150 and r14244.'),
        row('oorexx2cpp/include/minirexx_runtime.hpp', 'inline void traceLoopEnd(int saved, bool again) {', 'The endLoop quirk followed.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'inline void traceLineOut(const std::string &line) {', 'TraceObject output.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'struct InvocationTrace {', 'The >I> / <I< lines.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'inline bool interpretCanTrace(const std::string &code) {', 'INTERPRET refused while tracing.'),
        row('oorexx2cpp/core/RxStream.cls', '::method methodBodyTrace', 'Which bodies are traced.'),
    ]))

ARTICLES.append(article(
    'rx2cpp.tracebacks', 'architecture', 'Tracebacks of errors in compiled code',
    "Since f6ca550 the TRACEBACK and POSITION of an error in compiled code are the interpreter's: the clauses that "
    "ran, with line numbers, indentation and source text (before, the wrapper's internals: RX2CPP_MAIN, CALLWITH). Each "
    "compiled body has a static table of its clauses (rx::ClauseInfo: line, block depth, text) and a frame on the thread "
    "(rx::CodeFrame _rxCF) whose index every clause sets; a native entry pushes a frame with its name. "
    "rx::SyntaxCondition and rx::RaiseToCaller record the frames when they are made, since the C++ frames are gone when "
    "the error is trapped. rx::compiledTraceback then puts the condition object the interpreter made right.",
    None,
    [
        "Indentation = ThreadState::traceIndent (the level's base) + the clause's depth + CodeFrame::bias. Only the ends "
        "of loops change bias (endLoop unindents once more after a second pass); blocks with a loop inside set it back.",
        "compiledTraceback drops helper frames (packages rx2cpp_*), our native entries, stubs and the launcher, puts the "
        "compiled clauses in and keeps interpreted frames between them (sortWith). It leaves an object alone that was put "
        "right in an inner entry.",
        "An error leaves compiled code as that condition object (raiseSyntaxIn, RaiseConditionObject): "
        "Activity::raiseConditionObject keeps the TRACEBACK it is given.",
        "A new statement or control clause needs its clause entry (RxHybridCompiler~clauseLineCode), or the frame names "
        "the clause before it.",
        "Release every reference from ArrayAt / DirectoryAt / SendMessage (rxobj::LocalRefs): unreleased ones made each "
        "trapped error slower than the last (400 us at 40,000 errors, 88 us now, 66 before tracebacks).",
        "Cost otherwise: +0.7% instructions on pbench2.",
    ],
    ['traceback', 'TRACEBACK', 'POSITION', 'STACKFRAMES', 'CodeFrame', 'ClauseInfo', 'source lines'],
    [
        sec(H, H_CTX, 'STACKFRAMES of compiled code, .CONTEXT as a value: stand-ins, element -1 of the clause table.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/context_value.rex', 'Fixture: .CONTEXT as a value.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/context_frames.rex', 'Fixture: STACKFRAMES in detail.'),
        sec(H, H_TB, 'Source lines in tracebacks: design, cost, what is left.'),
        sec(H, H_CLINE, 'Clause lines of END, WHEN, CATCH, FINALLY; the design.'),
        sec(H, H_GATE_TB, 'Gated with f6ca550; merged to main as 81849f2.'),
        row('oorexx2cpp/include/minirexx_runtime.hpp', 'struct CodeFrame {', 'rx::CodeFrame.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'inline void compiledTraceback(', 'rx::compiledTraceback.'),
        row('oorexx2cpp/hybrid/compiler/RxHybridCompiler.cls', '::method clauseEntry', 'The clause table entries.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/traceback.rex', 'Fixture: cases A-U, identical to r14244 and r14327.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/native_frames.rex', 'Fixture: native methods on top, helpers, INTERPRET labels, FORWARD.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/clause_line.rex', 'Fixture: SIGL and POSITION, cases A-N.'),
    ]))

# Carried from v0.6 (summaries as they were; provenance recomputed against the new archive).
CARRY = {
    'rx2cpp.lanes': [
        sec(H, "## Performance: the IBM REXX compiler's techniques", 'Native fast paths keep interpreter results byte for byte.'),
        whole('oorexx2cpp/native/NativeLibraryEmitter.cls', 'Native library emitter: dispatch tables, constants, PROTECTED handling.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/string_match.rex', 'Native STARTSWITH / ENDSWITH / MAKEARRAY, identical to the interpreter.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/nil_compare.rex', 'Comparisons with .nil answered natively, identical to the interpreter.'),
        whole('oorexx2cpp/native/fixtures/cycles_array/xheap.rex', 'A cycle through a natively made Array subclass is collected.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/stem_object_values.rex', 's.[tail] = object and ITEMS answered by the native stem.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/collection_union.rex', 'StringTable / Directory UNION natively, interpreter order.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/internal_exit.rex', 'EXIT in internal routines reached by CALL without a C++ exception.'),
    ],
    'rx2cpp.epoch': [
        whole('oorexx2cpp/include/rx_api_epoch.hpp', 'Epoch design, PURE/BUMPS lists (ThrowObject bumps) and static asserts.'),
        sec(H, '## The interpreter epoch and environment symbols', 'Epoch and environment-symbol cache summary.'),
    ],
    'rx2cpp.environment-symbols': [
        sec(H, '## The interpreter epoch and environment symbols', 'Environment cache, calibration, fixed class tables taken at load.'),
        row('oorexx2cpp/include/rx_object_bridge.hpp', 'struct FixedClassTables {', 'FixedClassTables: copies taken once, read with StringTableAt.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/env_epoch.rex', 'Fixture for the cache with method entries and UNKNOWN.'),
        row('oorexx2cpp/include/rx_api_epoch.hpp', 'struct QuietEpoch {', 'QuietEpoch: a kept lookup does not move the epoch.'),
    ],
    'rx2cpp.security-managers': [
        sec(H, '## Security managers in compiled code', 'Every check, manager taken at activation start, checked cases, gaps.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/security_manager.rex', 'Fixture identical to the interpreter.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/security_same_activation.rex', 'Same-activation protected send not checked; later routine checked.'),
        whole('oorexx2cpp/native/fixtures/program_constructs/security_internal_sends.rex', 'Protected MAKESTRING and = reached by language operations.'),
        row('oorexx2cpp/native/test_program_constructs3.sh', 'check security_manager ', 'Test script running the security fixtures.'),
    ],
}
for aid, prov in CARRY.items():
    a = json.load(open(os.path.join(V6, 'packs', 'rx2cpp', 'articles', aid + '.json')))
    a['version'] = VERSION
    a['provenance'] = prov
    ARTICLES.append(a)

ARTICLES.append(article(
    'rx2cpp.performance', 'qualification', 'Performance: where compiled code wins and how it was measured',
    "Gains come from not tokenising, direct calls and the IBM REXX/370 compiler's techniques (Tom Dyer's brief): stems "
    "as arrays, machine-integer loop counters and operators, native registers. A "
    "callgrind-led series (2026-10-29 to 11-06) cut the native compiler compiling rexxcps.rex from 6,705 M to "
    "2,968 M instructions (-55.7%; steps in the HANDOFF sections cited) and pbench2 one pass 50.94 G -> 40.88 G. "
    "Benchmark pbench2 (Josep Maria Blasco's Rexx Parser benchmark, 3 passes): on " + GATED + " against trunk r14482, "
    "Debug 4.19x, Release 1.61x; one pass 33.3e9 instructions (f79d9f7). The ratio follows the machine's memory; merge gate of main " + MAIN + ": " +
    MG[0] + " Debug, " + MG[1] + " Release; fee227f (r14150): 4.30x / 1.71x. Compare "
    "ratios within one sitting only. INTERPRET in a loop "
    "(interpret_bench.rex, Release, 16,000): literal string 0.15 s compiled, 0.13 s interpreted (0.48 before rolling); "
    "computed values 0.18 / 0.34 (13.3 before); in a called routine 0.2 / 0.08 (0.6 before 6a64653). Trapped errors, 5,000: SIGNAL 0.03 / 0.05 (0.19 before), an unknown "
    "message 144,000 instructions / 74,000 (250,000 before 812f965), a "
    "wrong argument about 200,000 / 85,000. Quote the Release ratio.",
    None,
    [
        "X = X || a || b and X ||= a append where the string is when nobody else holds it (rx::Append, rules/StmtAssign.cls); "
        "objects, traced bodies and other forms take the || messages.",
        "rx::notePressure asks the interpreter to collect after a volume of string churn that grows with the process "
        "(8 MB at least); a fixed 8 MB was 9 of the generator's 10 minutes.",
        "Calls (f79d9f7): ::ATTRIBUTE getters have no activation (rx::attributeValue); super sends find their table once per "
        "class (superTable); operators to instances make no argument vector; the routine class is one shared object.",
        "Rolled loops (Tom Dyer's design, b7a5dbe): a DO loop with INTERPRET clauses goes to the interpreter once. "
        "rules/LoopRoll.cls qualifies it at translation, rx::rollLoop at its start, RX2CPP_ROLL each string; a string that "
        "could leave the level hands the pass back to compiled code at that clause, evaluated once. RX2CPP_NO_ROLL=1: off.",
        "Local references: an API call's cost grows with the activation's table of them. Every reference taken in a function that a "
        "loop can reach goes through rxobj::LocalRefs; errors through rxobj::takePending. 40,000 unknown messages took 27.8 s "
        "until 6a64653. Measure at two sizes of n: the time per item must not grow.",
        "Errors: a C++ exception costs about 23,000 instructions for every frame it passes that has something to destroy. Leave the "
        "block that owns the locals first, then throw (EnvObject::sent, throwSendError).",
        "Do not try natively what cannot work: plainArgSpec rejects a wrong argument before the attempt, which threw once here and "
        "again in the interpreter.",
        "RxLexer~tokensOf shares the last tokens between the passes over a package: never change them.",
        "Every fast path keeps the interpreter's results byte for byte; it checks its case at run time and otherwise "
        "falls back; it needs a fixture that fails when the path is not taken, or a profile that shows it taken.",
        "Time on an idle machine, one job at a time; report interpreted and compiled side by side, Debug and Release.",
        "Report numbers with the commit and the reference interpreter they were measured on.",
        "The r13762 rows started a new baseline: r13640 changed the interpreter's memory allocator and the Release "
        "interpreted lane fell from ~52-61 s (r13550) to 33.9 s; ratios against r13550 rows are not comparable.",
        "When a ratio moves by less than ~6%, the check is a same-host interleaved A/B of the two libraries, the order "
        "alternated too (f506843 always ran second: part of its apparent 5% loss).",
        "Open: f506843 may be up to 4% slower than 940b575 on pbench2 (six runs each, within the noise); no count shows why.",
        "Use callgrind (valgrind --tool=callgrind; callgrind_annotate --tree=caller) on one pass: instruction counts "
        "are exact and unaffected by load.",
        "In compiled INTERPRET every native API call takes and gives back the kernel lock (~500 instructions) and "
        "ReleaseLocalReference costs ~1.4k: count the API calls first.",
    ],
    ['performance', 'benchmark', 'pbench2', 'callgrind', 'rexxcps', 'allocator', 'interpret_bench'],
    [
        sec(H, '## Compact strings (2026-10-29)', 'Compact strings: Value 56 bytes, rexxcps instructions.'),
        sec(H, '## BIF dispatch without strlen chains', 'The callgrind series, instruction counts per commit, rexxcps 1.16x.'),
        sec(H, '## Call-path costs (callgrind, 2026-10-27)', 'Earlier call-path work.'),
        sec(H, '## Trips to the interpreter (2026-10-24)', 'Trip cost and counting.'),
        row(PB, '2026-12-04, db29905 (wip;', 'pbench2 Debug r13762 row, new baseline.'),
        row(PB, '2026-12-04, db29905, **Release interpreter**', 'pbench2 Release r13762 row.'),
        row(PB, '2026-12-05, 3463038 (wip;', 'pbench2 Debug r13811: 4.07x.'),
        row(PB, '2026-12-05, 3463038, **Release interpreter**', 'pbench2 Release r13811: 1.44x.'),
        row(PB, '2026-12-07, 52a4d5e (wip;', 'pbench2 Debug r13811: 4.05x.'),
        row(PB, '2026-12-07, 52a4d5e, **Release interpreter**', 'pbench2 Release r13811: 1.52x.'),
        row(PB, '2026-12-08, 055329a (wip;', 'pbench2 Debug r13811: 3.90x.'),
        row(PB, '2026-12-08, 055329a, **Release interpreter**', 'pbench2 Release r13811: 1.45x.'),
        row(PB, '2026-12-08, 4c6d02d (main', 'Merge gate, Debug r13811: 3.98x.'),
        row(PB, '2026-12-08, 4c6d02d, **Release interpreter**', 'Merge gate, Release r13811: 1.38x.'),
        row(PB, '2026-12-11, 451b4db (wip;', 'pbench2 Debug r13929: 4.09x.'),
        row(PB, '2026-12-11, 451b4db, **Release interpreter**', 'pbench2 Release r13929: 1.47x.'),
        row(PB, '2026-12-11, 2fe9638 (main', 'Merge gate, Debug r13929: 4.06x.'),
        row(PB, '2026-12-11, 2fe9638, **Release interpreter**', 'Merge gate, Release r13929: 1.44x.'),
        row(PB, '2026-12-11, 9e52944 (wip;', 'pbench2 Debug r13929: 4.19x.'),
        row(PB, '2026-12-11, 9e52944, **Release interpreter**', 'pbench2 Release r13929: 1.44x.'),
        row(PB, '2026-12-11, 71335f0 (main', 'Merge gate, Debug r13929: 4.04x.'),
        row(PB, '2026-12-11, 71335f0, **Release interpreter**', 'Merge gate, Release r13929: 1.48x.'),
        row(PB, '2026-12-11, 3a5ee9c (wip;', 'pbench2 Debug r13949: 4.19x.'),
        row(PB, '2026-12-11, 3a5ee9c, **Release interpreter**', 'pbench2 Release r13949: 1.41x.'),
        row(PB, '2026-12-11, ad06df9 (main', 'Merge gate of 3a5ee9c, Debug r13949: 4.10x.'),
        row(PB, '2026-12-11, ad06df9, **Release interpreter**', 'Merge gate of 3a5ee9c, Release r13949: 1.40x.'),
        row(PB, '2026-12-11, 5918790 (wip;', 'pbench2 Debug r13949: 3.94x (slow sitting).'),
        row(PB, '2026-12-11, 5918790, **Release interpreter**', 'pbench2 Release r13949: 1.38x.'),
        row(PB, '2026-12-19, ac93f94 (main', 'Merge gate of 5918790, Debug r13949: 4.10x.'),
        row(PB, '2026-12-19, ac93f94, **Release interpreter**', 'Merge gate of 5918790, Release r13949: 1.53x.'),
        row(PB, '2026-12-19, 91276c9 (wip;', 'pbench2 Debug r14150: 3.31x (slow sitting).'),
        row(PB, '2026-12-19, 91276c9, **Release interpreter**', 'pbench2 Release r14150: 1.50x.'),
        row(PB, '2026-12-19, fee227f (wip;', 'pbench2 Debug r14150: 4.30x.'),
        row(PB, '2026-12-19, fee227f, **Release interpreter**', 'pbench2 Release r14150: 1.71x.'),
        row(PB, '2026-12-19, cb8fbe3 (main', 'Merge gate of fee227f, Debug r14150: 3.99x.'),
        row(PB, '2026-12-19, cb8fbe3, **Release interpreter**', 'Merge gate of fee227f, Release r14150: 1.61x.'),
        row(PB, '2026-12-22, a2e20a3 (wip;', 'pbench2 Debug r14244: 3.44x (slow sitting).'),
        row(PB, '2026-12-22, a2e20a3, **Release interpreter**', 'pbench2 Release r14244: 1.66x.'),
        row(PB, '2026-12-22, 93b277c (main', 'Merge gate of a2e20a3, Debug r14244: 3.43x.'),
        row(PB, '2026-12-22, 93b277c, **Release interpreter**', 'Merge gate of a2e20a3, Release r14244: 1.52x.'),
        row(PB, '2026-12-24, f6ca550 (wip;', 'pbench2 Debug r14244: 3.59x.'),
        row(PB, '2026-12-24, f6ca550, **Release interpreter**', 'pbench2 Release r14244: 1.06x (unsteady machine).'),
        row(PB, '2026-12-24, 81849f2 (main', 'Merge gate of f6ca550, Debug r14244: 3.95x.'),
        row(PB, '2026-12-24, 81849f2, **Release interpreter**', 'Merge gate of f6ca550, Release r14244: 1.19x.'),
        row(PB, '2026-12-24, 5b459c2 (wip;', 'pbench2 Debug r14327: 4.09x.'),
        row(PB, '2026-12-24, 5b459c2, **Release interpreter**', 'pbench2 Release r14327: 1.25x.'),
        row(PB, '2026-12-24, 940b575 (main', 'Merge gate of 5b459c2, Debug r14327: 3.94x.'),
        row(PB, '2026-12-24, 940b575, **Release interpreter**', 'Merge gate of 5b459c2, Release r14327: 1.35x.'),
        row(PB, '2026-12-25, 75fd102 (wip;', 'pbench2 Debug r14327: 4.28x.'),
        row(PB, '2026-12-25, 75fd102, **Release interpreter**', 'pbench2 Release r14327: 1.20x; instructions and cache misses.'),
        row(PB, '2026-12-25, f506843 (main', 'Merge gate of 75fd102, Debug r14327: 4.24x.'),
        row(PB, '2026-12-25, f506843, **Release interpreter**', 'Merge gate of 75fd102, Release r14327: 1.09x.'),
        row(PB, '2026-12-26, f79d9f7 (wip;', 'pbench2 Debug r14383: 4.58x.'),
        row(PB, '2026-12-26, f79d9f7, **Release interpreter**', 'pbench2 Release r14383: 1.71x; instructions.'),
        row(PB, '2026-12-26, 3d7b113 (main', 'Merge gate of f79d9f7, Debug r14383: 4.25x.'),
        row(PB, '2026-12-26, 3d7b113, **Release interpreter**', 'Merge gate of f79d9f7, Release r14383: 1.59x.'),
        row(PB, '2026-12-27, b7a5dbe (wip;', 'pbench2 Debug r14383: 3.76x.'),
        row(PB, '2026-12-27, b7a5dbe, **Release interpreter**', 'pbench2 Release r14383: 1.64x.'),
        row(PB, '2026-12-27, df68a45 (main', 'Merge gate of b7a5dbe, Debug r14383: 4.21x.'),
        row(PB, '2026-12-27, df68a45, **Release interpreter**', 'Merge gate of b7a5dbe, Release r14383: 1.66x.'),
        row(PB, '2026-12-27, 6a64653 (wip;', 'pbench2 Debug r14383: 4.22x.'),
        row(PB, '2026-12-27, 6a64653, **Release interpreter**', 'pbench2 Release r14383: 1.57x.'),
        row(PB, '2026-12-27, b96f403 (main', 'Merge gate of 6a64653, Debug r14383: 4.35x.'),
        row(PB, '2026-12-27, b96f403, **Release interpreter**', 'Merge gate of 6a64653, Release r14383: 1.73x.'),
        row(PB, '2026-12-29, 812f965 (wip;', 'pbench2 Debug r14383: 4.34x.'),
        row(PB, '2026-12-29, 812f965, **Release interpreter**', 'pbench2 Release r14383: 1.74x.'),
        row(PB, '2026-12-29, db5f0fc (main', 'Merge gate of 812f965, Debug r14383: 4.09x.'),
        row(PB, '2026-12-29, db5f0fc, **Release interpreter**', 'Merge gate of 812f965, Release r14383: 1.74x.'),
        row(PB, '2026-12-29, 5fc97a8 (wip;', 'pbench2 Debug r14383: 4.50x.'),
        row(PB, '2026-12-29, 5fc97a8, **Release interpreter**', 'pbench2 Release r14383: 1.83x.'),
        row(PB, '2026-12-29, 917a1da (main', 'Merge gate of 5fc97a8, Debug r14383: 4.07x.'),
        row(PB, '2026-12-29, 917a1da, **Release interpreter**', 'Merge gate of 5fc97a8, Release r14383: 1.74x.'),
        row(PB, '2026-12-31, ' + GATED + ' (wip;', 'pbench2 Debug r14482: 4.19x.'),
        row(PB, '2026-12-31, ' + GATED + ', **Release interpreter**', 'pbench2 Release r14482: 1.61x.'),
        row(PB, '2026-12-31, ' + MAIN + ' (main', 'Merge gate, Debug r14482: ' + MG[0] + '.'),
        row(PB, '2026-12-31, ' + MAIN + ', **Release interpreter**', 'Merge gate, Release r14482: ' + MG[1] + '.'),
        sec(H, H_PROP, 'The cost of a wrong argument.'),
        sec(H, H_LEVEL, 'The cost of an unknown message: what a C++ exception costs per frame.'),
        sec(H, H_COST, 'INTERPRETs in called routines, trapped errors: seconds before, now and interpreted.'),
        whole('oorexx2cpp/ootest/error_bench.rex', 'The cost of a trapped error, by kind.'),
        sec(H, H_ROLL, 'Loops of INTERPRETs: seconds before, now and interpreted.'),
        whole('oorexx2cpp/rules/LoopRoll.cls', 'Which loops are rolled, and their text.'),
        sec(H, H_HOT, 'Calls on the hot paths: what was dear and what was done.'),
        sec(H, H_SPEED, 'The generator 14 times faster; rx::Append; the forced collections.'),
        sec(H, H_GATE_SP, 'Why the Release ratio moves: instructions and cache misses.'),
        sec(H, H_GATE_TB, 'The noisy sitting and the instruction count: +0.7%.'),
        sec(H, H_GATE_A2, 'The slow Debug lane and the alternated control run of main and a2e20a3.'),
        sec(H, H_GATE_912, 'The slow Debug lane and the alternated control run under r14150 and r13949.'),
        sec(H, H_GATE_591, 'The slow sitting and the control run of two builds.'),
        sec(H, H_ICOST, 'INTERPRET cost: callgrind per INTERPRET and wall times, before and after.'),
        sec(H, H_GATE_EA5, 'A/B check method: no cost from FINALLY / THROW; container spread.'),
    ]))

ARTICLES.append(article(
    'rx2cpp.test-selection', 'operations', 'Test selection by measured reads and coverage (work in progress only)',
    "The blast-radius check (Tom Dyer's idea): ootest/test_reads.tsv records, for each test script, the tracked files "
    "it read during a full regression and its duration; ootest/test_coverage.tsv records, per C/C++ file, function "
    "ranges and the lines each script ran (tools/record_coverage.sh builds with --coverage). tools/select_tests.rex "
    "reads changed files (and changed lines) and prints RUN / ALL / NONE with a TIME estimate; tools/run_selected.sh "
    "[BASE] runs the selection, JOBS=N at a time, BASE=ALL everything. A changed function selects only the scripts that "
    "ran it (median 35 scripts against 120-133 by file); a mutation check (opMul off by one) failed 19 scripts, all "
    "among the 43 selected. For checks while working; the merge gate stays the full regression.",
    [
        "Changed since main: tools/run_selected.sh",
        "Everything, two at a time: BASE=ALL JOBS=2 tools/run_selected.sh",
        "Refresh test_reads.tsv and test_coverage.tsv from a full regression after merging C/C++ changes.",
    ],
    [
        "The coverage speaks for a BASE only while no C/C++ file differs from the commit it was measured at; otherwise "
        "the selector falls back to selection by file and says so.",
        "Nothing runs beside a timed benchmark: a selector trial during a merge gate made the gate run again.",
    ],
    ['test selection', 'coverage', 'blast radius', 'run_selected'],
    [
        sec(H, '## Test selection by measured reads', 'Reads, coverage, selector, soundness check.'),
        whole('oorexx2cpp/tools/select_tests.rex', 'The selector.'),
        whole('oorexx2cpp/tools/run_selected.sh', 'Runs the selection.'),
    ]))

ARTICLES.append(article(
    'rx2cpp.known-differences', 'qualification', 'Known differences from the interpreter',
    "The authoritative list is the section 'Known differences that remain' of HANDOFF_2026-10-13.md plus the gaps "
    "recorded in its later update sections. Among them: PARSE SOURCE in a compiled routine called by the interpreter is "
    "a run-time error (call type unknown); an error that nothing traps "
    "shows the launcher's line in 'running X line N' when a host application (not the rexx command) runs the program; "
    "11.1 for a deep recursion comes at a lower depth than interpreted; "
    "TRACE A, R, L, C are traced since " + TRACEC + " (rx2cpp.tracing), but a TraceObject "
    "from compiled code has INVOCATION 0 and STACKFRAME .nil; TRACE I and interactive tracing are refused (98.900); in a combined library all files share one "
    "package; SUPER as a value is unset; REPLY runs the code before the reply on the method's own thread; GUARD WHEN "
    "may evaluate its expression more often. RAISE HALT / NOMETHOD into an interpreted caller: since db29905 "
    "(#2202, r13762) the error is made where it is raised when compiled code knows the sender; an interpreter caller's "
    "traps are still not visible.",
    None,
    [
        "CALL and SIGNAL from an INTERPRET string to the method's labels match the interpreter since 0286bf6 (they were "
        "43.1 and 16.1); EXIT, RAISE with and without RETURN and CALL ON in a string, and the trace of a failing "
        "command (was the command helper's clause), since 451b4db; a CALL ON set by the string is kept after it since "
        "5918790.",
        "INTERPRET in an internal routine (451b4db): a SIGNAL OFF SYNTAX in the string lets an ordinary error "
        "through as the raiseExit form; a level with both a CATCH clause and a trap path traces a command of the "
        "string at an indentation below two one level too deep.",
        "Tracebacks are right since f6ca550 (rx2cpp.tracebacks). An uncaught error of the main program is shown by "
        "compiled code with its own line since 6a64653 (rx2cpp_uncaught; on the way through the launcher "
        "Activity::reraiseException would set POSITION to the launcher's). STACKFRAMES has the compiled ones too since 3066ae3 (stand-ins; INVOCATION and CONTEXT are .nil).",
        "NOSTRING for a built-in's arguments and a stem's ||, DO WITH INDEX / ITEM, DO OVER a string, object tails and an "
        "object in RC match since f79d9f7.",
        "INTERPRET strings: the 35 cases of interpret_loop_ways.rex match since 812f965. Open: "
        ".CONTEXT~EXECUTABLE~SOURCE is empty; .CONTEXT~INVOCATION is refused.",
        "Open: an external HALT (Ctrl-C) in a compiled program is error 4.1 also with SIGNAL ON HALT or CALL ON HALT; USE ARG "
        ">name (a reference argument) is refused by the translator.",
        "A difference not on the list is a bug: fix it or add it to the list with the reason.",
        "Remove an entry only with a fixture that proves the behaviour now matches.",
    ],
    ['known differences', 'limitations', 'gaps'],
    [
        sec(H, '## Known differences that remain', 'Known differences that remain.'),
        sec(H, H_R13762, '#2202 port and its gaps; INTERPRET traps not taken.'),
        sec(H, H_TRAMP, 'EXIT, plain RAISE and CALL ON in a string, and the command trace, matched; what is left.'),
        sec(H, H_GATE_055, 'The FINALLY failure left (TRACE).'),
        sec(H, H_R13929, 'The two INTERPRET limits left by the internal-routine trap.'),
        sec(H, H_ICALLON, 'CALL ON set by a string now kept; the limit left (an unrun branch).'),
        sec(H, H_GATE_912, 'The traceback source-line tests and TEST_TRACE_PAUSE_AT_CATCH.'),
        sec(H, H_GATE_FEE, 'The compiled-only failures left on fee227f.'),
        sec(H, H_TB, 'What is left of tracebacks.'),
        sec(H, H_NM, 'The NOSTRING and SENDWITH tickets.'),
        sec(H, H_CTX, 'What now matches, and what is open.'),
        sec(H, H_HOT, 'What now matches, and what is still open.'),
        sec(H, H_GATE_TB, 'The one compiled-only failure left (the same since).'),
        sec(H, H_R14244, '11.1 at a lower depth.'),
    ]))

ARTICLES.append(article(
    'rx2cpp.interpreter-bugs', 'references', 'ooRexx interpreter bugs found by rx2cpp, and checking trunk first',
    "Compiling real code exercises the native API harder than most users and has found interpreter bugs (reproductions "
    "and patches: ootest/interpreter_bugs/). Fixed upstream: ReleaseGlobalReference (#2100, r13257), the uninit count "
    "(#2102, r13259, before we found it), SysStemSort (#2120, r13284), the per-call /proc/self/maps read (#2106, "
    "r13267). Ready to file, as recorded (Tom Dyer files; TICKET_bug2.md with ooRexx-native-arg-error.patch, verified "
    "on a trunk a4210fc build): an argument error from processArguments of a native method called by native code "
    "leaves a NativeActivation pointing at an unwound C stack. The reference is now trunk r14482, so those fixes are "
    "in the oracle; trunk changes that alter compiled-code behaviour are ported before the reference moves "
    "(r13762: ThrowObject, FR #892, #1743, #2202; r13811: #2203; r13929: #2212, #2215; r13949: #2217; r14150: the "
    "message table; r14244: PARSE <n, #2271, with the gate of a2e20a3; r14327: #2314; r14383: nothing but tests; r14384 on, read to 83867e04 (r14482): nothing; the invariants list each range).",
    [
        "Reproduce with a minimal program and a control.",
        "Check ooRexx trunk (git mirror github.com/ooRexx/ooRexx; git-svn-id gives the revision) for a fix first.",
        "Build trunk and run the reproduction unpatched and patched; record both results in the ticket.",
        "If not fixed, write the ticket with the reproduction and a patch; Tom Dyer files it.",
    ],
    [
        "A ticket written without checking trunk was stale once (bug 5) and must not happen again.",
        "rx2cpp must be correct with or without an upstream fix.",
        "r13858-r13929 (2026-12-10): #2212's CALL ON order and #2215's ADDRESS / TRACE through INTERPRET ported, "
        "#2210 already matched, the message table regenerated (707 texts); checking for #2215 found compiled code never "
        "passed ADDRESS or TRACE into a string at all. A RAISE SYNTAX without RETURN in an internal routine was found "
        "by the probes, not in trunk's list.",
        "r13930-r13949 (2026-12-11): #2217 (r13934: EXIT in a CALL ON handler, pending handlers with DO ... FINALLY) "
        "ported in 3a5ee9c before the reference moved; its fixture also found that compiled code lacked "
        "isErrorPending (fixed with it); #2218 (export / set / unset) is the interpreter's command handler: nothing to port.",
        "r13950-r14150 (2026-12-19, 98 commits on main/trunk): stream fixes (#1396, #2223, #2226, #2251), ADDRESS WITH "
        "(#2233, #2250), RANDOM's seed (#2235), #2228 (::ROUTINE EXTERNAL), #2221 (yield), #2230 and #2231 (same "
        "results) and the RexxUtil, ooDialog, ooSockets and WebAssembly work run in the interpreter compiled code calls "
        "(stream objects, the ADDRESS WITH helper, EXTERNAL declarations); compiled RANDOM seeds from std::random_device, "
        "not srand's sum. Nothing to port; four new message texts (48.5, 48.6, 93.988, 93.989), none raised by "
        "compiled code itself, went into include/extlib_messages.inc with the move (91276c9).",
        "r14151-r14244 (2026-12-22, 43 commits): #2271 PARSE <n (RexxTarget::backwardLength) ported in a2e20a3; "
        "#2266 TRANSLATE's null input table, #2267 caseless compares and #2263 D2X / D2C run in the interpreter "
        "compiled code calls (identical); #2264, #2270, #2273, #2275, #2261, #2274 are activation, parser and GC "
        "fixes compiled internal calls do not go through. No message text changed. Fixture trunk_r14244.rex; its case "
        "E found that compiled code lacked Activity::checkStackSpace (11.1, ported with it).",
        "r14267-r14327 (2026-12-23, 29 commits): #2314 ** with an exponent that rounds to -1 (oorexxWholeNumber) ported in "
        "5b459c2; the rest runs in the interpreter. Fixture trunk_r14327.rex.",
        "r14328-r14383 (2026-12-25, 25 commits): #2323 (NAME= without a value) and #2316 (a missing result of == or AVAILABLE) "
        "run in the interpreter and match; #2332 led to RC keeping a handler's object. Fixture trunk_r14383.rex.",
        "r14384-r14482 (to 2026-12-30, 5.4.0): #2326, #2299, #2342, #2340, #2343, #2349, #2350, #2345 and #2355 (HALT): "
        "nothing to port; the reference is r14482 since 2026-12-30.",
    ],
    ['interpreter bugs', 'trunk', 'upstream', 'tickets'],
    [
        sec(H, '## Interpreter bugs found', 'Interpreter bug status against trunk.'),
        whole('oorexx2cpp/ootest/interpreter_bugs/TICKET_bug2.md', 'Bug 2 ticket checked against trunk a4210fc.'),
        whole('oorexx2cpp/ootest/interpreter_bugs/BUG_REPORTS.md', 'Status of every bug.'),
        sec(H, H_R13762, 'Trunk r13554-r13762 changes ported or checked.'),
        sec(H, H_R13811, 'Trunk r13763-r13811 changes checked (#2203).'),
        sec(H, H_GATE_028, 'Trunk r13815-r13818 checked before the gate.'),
        sec(H, H_FRULE, 'checkFinallyExit / findFinallyExit ported for INTERPRET and internal routines.'),
        sec(H, H_TRAMP, 'Trunk r13819-r13857 checked; raise / raiseExit / exitFrom read for the trampoline.'),
        sec(H, H_R13929, 'Trunk r13858-r13929 checked; #2210-#2216; #2212 and #2215 ported.'),
        sec(H, H_ICOST, 'Trunk r13930-r13949 checked: #2217 to port, #2218 nothing.'),
        sec(H, H_P2217, '#2217 ported; the reference moves to r13949.'),
        sec(H, H_R14150, 'Trunk r13950-r14150 read: nothing to port; the kit rebuilt after a container restart.'),
        sec(H, H_MOVE, 'The reference moves to r14150; the message table regenerated.'),
        sec(H, H_NM, 'Trunk r14267-r14327 read; #2314 ported; the reference moves to r14327.'),
        sec(H, H_R14244, 'Trunk r14151-r14244 read; PARSE <n ported; the reference moves to r14244.'),
    ]))

ARTICLES.append(article(
    'rx2cpp.people-and-upstream', 'references', 'People, roles and related upstream work',
    "Architecture and direction: Tom Dyer (hc3). Coding: ChatGPT sessions (object features, built-ins) and Claude "
    "sessions (threading, operators, external libraries, numeric, signal/raise, library support, performance, security "
    "managers, CATCH / FINALLY / THROW, ::OPTIONS SYNTAX, INTERPRET labels, TRACE A, R, L, C, the trunk r13550 to r14482 moves, 11.1). "
    "Josep Maria Blasco "
    "(EPBCN) wrote the Rexx Parser and pbench2, the RFE #31 prototypes and their test groups (CATCH, FINALLY, THROW; "
    "test/trunk's copies of 2026-12-19 found two rx2cpp gaps), "
    "and RexxCallback (FR #881, Rony G. Flatscher), which rx2cpp will test rather than reimplement. The Rexx Parser is "
    "now in trunk (extensions/parser 1.0); pbench2 keeps its pinned rexx-parser copy. SLAM (Tom Dyer's ooRexx_slam) "
    "found dead code and runs its ooTest groups against rx2cpp-compiled routines. BSF4ooRexx (Rony G. Flatscher) and "
    "oorexxpython are tested from compiled code.",
    None,
    [
        "Credit the architecture to Tom Dyer, the coding to the model or person who did it, and the tools used, in "
        "every update.",
        "Do not reimplement work another contributor has in progress upstream (FR #881).",
    ],
    ['people', 'credits', 'FR 881', 'RFE 31', 'SLAM', 'BSF4ooRexx', 'oorexxpython'],
    [
        sec(H, '## Feature request #881', 'FR #881 position.'),
        sec(H, '## BSF4ooRexx (Java) from compiled code', 'BSF4ooRexx from compiled code.'),
        sec(H, '## Dead code removed', 'SLAM finds and SLAM ooTest groups against compiled routines.'),
        sec(H, H_CATCH, 'RFE #31 prototypes and test groups (Josep Maria Blasco).'),
    ]))

ORDER = ['rx2cpp.start', 'rx2cpp.build-and-run', 'rx2cpp.qualification', 'rx2cpp.conditions', 'rx2cpp.tracing', 'rx2cpp.tracebacks', 'rx2cpp.lanes',
         'rx2cpp.epoch', 'rx2cpp.environment-symbols', 'rx2cpp.security-managers', 'rx2cpp.performance',
         'rx2cpp.test-selection', 'rx2cpp.known-differences', 'rx2cpp.interpreter-bugs', 'rx2cpp.people-and-upstream']
ARTICLES.sort(key=lambda a: ORDER.index(a['id']))
assert [a['id'] for a in ARTICLES] == ORDER

LESSONS_ADD = [
    {'topic': 'look for the refusal',
     'rule': "Before designing on a class of the interpreter, try the least program that needs it. A subclass of StackFrame looked "
             "possible and RexxObject::newRexx refuses it; a plain class that answers CLASS and ISA took its place in minutes."},
    {'topic': 'who else makes one',
     'rule': "A new invariant of a structure (element -1 of the clause table) must hold wherever one is made: search for every maker, "
             "not only the generator. A table made by hand crashed in the gate, four hours after a search of seconds would have shown it."},
    {'topic': 'without the host API',
     'rule': "Code for the host API also compiles without it (-Werror: two unused parameters, found by test_private_routines.sh). "
             "Run a script of the other build before the gate, not in it."},
]
CONTINUITY_DROP = ('baseline', 'oracle', 'fixed point', 'regression', 'ooTest RFE 31 groups', 'pbench2', 'trunk',
                   'test selection', 'gate order')
CONTINUITY_ADD = [
    {'topic': 'baseline',
     'value': "rx2cpp " + BASE + " on wip-2026-10-29 (gate and merge-gate records of " + GATED + "); main = " + MAIN +
              ", the merge --no-ff of " + GATED + " (RAISE PROPAGATE operands; RAISE to an interpreted caller; "
              "reference r14482); VERSION 0.30.18", 'sha256': SHA},
    {'topic': 'oracle',
     'rule': "The reference interpreter is the oracle; compiled output must be byte-identical. Reference: ooRexx trunk "
             "r14482 = 83867e04 (since 2026-12-30; Debug /home/claude/cc/jm/or14482 for tests, env "
             "/home/claude/cc/jm/env14482.sh; Release or14482r, env14482r.sh, the second benchmark lane; built by "
             "jm/build14482.sh with -DORX_BLD_LVL=14482); before: r14383, r14327, r14244, r14150, r13949, r13929, r13811, r13762, r13550, r13196."},
    {'topic': 'fixed point',
     'rule': "native/build_self.sh, from the real path: native and interpreted compiler output byte-identical; on "
             + GATED + " librx2cppc.so 731 s, native 21 s (Release r14482)."},
    {'topic': 'regression',
     'rule': "146 test scripts (native/test_*.sh, tests/test_*.sh), tools/run_all_recording.sh SNAPSHOT OUT 2, resumable "
             "on the same OUT; " + GATED + ": 146 of 146 in about 212 minutes. Wait for "
             "it inside the turn (lesson 'jobs die with the turn')."},
    {'topic': 'ooTest RFE 31 groups',
     'rule': "ootest/rfe31/run_group.sh, interpreted and compiled side by side, with test/trunk's copies of 2026-12-19 "
             "(CATCH 172 tests, FINALLY 222; THROW from github.com/JosepMariaBlasco/oorexx-bugs; sha256s in "
             "ootest/rfe31/README.md; kept in /home/claude/cc/rfe31/groups; ooTest 4.2.0 snapshot06 in "
             "/home/claude/cc/ootest). On " + GATED + " against r14482: CATCH 171/172, FINALLY 222/222, THROW 36/37; "
             "left: TEST_TRACE_PAUSE_AT_CATCH (?R, counted as an error); THROW "
             "TEST_PARSE_ERRORS fails interpreted too."},
    {'topic': 'pbench2',
     'rule': "Rexx Parser benchmark on " + GATED + " (r14482): Debug 40.5 s compiled / 169.7 s interpreted over two rounds (4.19x), "
             "Release 56.2 / 90.5 s over three (1.61x), the order turned; dumps identical (162,286 lines); merge gate " + MAIN + " " +
             MG[0] + " / " + MG[1] + ". The library's generation takes 43 s with the compiled compiler on Release, its compile about 14 minutes."},
    {'topic': 'trunk',
     'rule': "Check ooRexx trunk (git mirror github.com/ooRexx/ooRexx, branch master, /home/claude/cc/rfe31/trunk-gh) "
             "before any interpreter ticket and after a pause. Fixed upstream: r13257 #2100, r13259 #2102, r13267 #2106, "
             "r13284 #2120. Ported: r13554-r13762 ThrowObject, FR #892, #1743, #2202; r13811 #2203; r13858-r13929 #2212, "
             "#2215; r13930-r13949 #2217 with isErrorPending (pending handler); r13950-r14150 nothing (message table, "
             "711 texts); r14151-r14244 (43 commits) #2271 PARSE <n, and 11.1 found by its fixture; r14245-r14266 nothing; r14267-r14327 (29 commits) #2314; r14328-r14383 (25 commits) nothing but tests; r14384-r14482 (5.4.0) nothing."},
    {'topic': 'test selection',
     'rule': "tools/run_selected.sh [BASE] runs the scripts whose measured reads or coverage (ootest/test_reads.tsv, "
             "ootest/test_coverage.tsv) touch the changed files or functions; BASE=ALL JOBS=2 runs everything. For "
             "work in progress; the gate stays the full regression."},
    {'topic': 'gate order',
     'rule': "Full regression; ooTest CATCH / FINALLY / THROW; self-build fixed point; pbench2 Debug and Release; "
             "HANDOFF and README rows; merge --no-ff -F <file> of the gated commit; merge-gate pbench2 and its rows; then "
             "the sphere. All from real paths, each job waited for inside the turn. The TRACE work passed it with "
             "fee227f, the r14244 port with a2e20a3, the tracebacks with f6ca550, NOMETHOD with 5b459c2, the generator's speed with 75fd102, the hot paths with f79d9f7, loops of INTERPRETs with b7a5dbe, single INTERPRETs and errors with 6a64653, strings and their level with 812f965, RAISE PROPAGATE with 5fc97a8, .CONTEXT and STACKFRAMES with " + GATED + ". Next: "
             "an external HALT, USE ARG >name, .CONTEXT~EXECUTABLE~SOURCE."},
]

README = """# rx2cpp compiler sphere v0.27

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

Grounded baseline:
- commit `""" + BASE + """` on `wip-2026-10-29`: the gate and merge-gate records of `""" + GATED + """`. Main is
  `""" + MAIN + """`, the merge --no-ff of `""" + GATED + """` after the full regression 146/146, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14482). .CONTEXT works as a value; STACKFRAMES has compiled activations.
- artifact `""" + AN + """`, made with
  `git archive --format=zip """ + BASE + """ oorexx2cpp > """ + AN + """`
- SHA-256 `""" + SHA + """`

Every article's `provenance[]` names a member of that archive (with lines where the claim is a section or a row).
The archive is not vendored here; regenerate it from the repository with the command above and check the digest.

This sphere is documentation/continuity, not the compiler. It inherits the shared ooRexx source-navigation
services of the `oorexx` sphere.

Start:

    gopher --profile rx2cpp context rx2cpp --full
    gopher --profile rx2cpp search 'FINALLY' --sphere rx2cpp

Articles: start, build-and-run, qualification, conditions, tracing, tracebacks, lanes, epoch, environment-symbols,
security-managers, performance, test-selection, known-differences, interpreter-bugs, people-and-upstream.
Corpora: rx2cpp.lessons, rx2cpp.continuity.
"""

CHANGELOG = """# Changelog

## 0.27 (2026-12-31)
- Rebased on rx2cpp """ + BASE + """ (archive sha256 """ + SHA[:8] + """...""" + SHA[-6:] + """): the gate and merge-gate
  records of """ + GATED + """, merged to main as """ + MAIN + """; reference interpreter ooRexx trunk r14482.
- tracebacks: STACKFRAMES of compiled code, .CONTEXT as a value. conditions: the frame of a compiled routine.
  known-differences: three items closed, two new (an external HALT, USE ARG >name).
- qualification: the """ + GATED + """ gate and the merge gate (""" + MG[0] + """ / """ + MG[1] + """).
- 3 lessons added; continuity records replaced.

"""

RUN_SH = """#!/bin/sh
set -eu
: "${GOPHER:?set GOPHER to LLM Gopher v0.22+}"
T=${TMPDIR:-/tmp}/rx2cpp-sphere.$$
"$GOPHER" --profile rx2cpp context rx2cpp --full > $T.ctx
for id in """ + ' '.join(ORDER) + """; do
    grep -q "\\"$id\\"" $T.ctx || { echo "FAIL context lacks $id"; exit 1; }
done
for term in baseline 'merged commit' 'flat profiles' 'security manager' epoch 'fixed point' trunk pbench2 plan42 \\
            CATCH FINALLY THROW 'no-result' r14244 allocator 'test selection' run_group Werror trampoline 'local references' \\
            'trace indentation' 'case a fix can break' 'String subclass' 'hot loop' 'pending handler' 'job limit' \\
            'restart takes' 'host moves' 'two spellings' 'interpreter mixin' 'inside the turn' 'SIGSEGV' 'NOMETHOD' 'two sizes' r14327 'finds itself' 'sample the running' generator 'callers before code' 'DO WITH' r14383 'names a program can list' 'errors line' 'measure at two sizes' 'the other build' 'names are not identity' 'ask the oracle for every form' 'two duties' 'caller of the other kind' 'look for the refusal' r14482; do
    "$GOPHER" --profile rx2cpp search "$term" --sphere rx2cpp > $T.s
    grep -q '"class": "FOUND"' $T.s || { echo "FAIL search $term"; exit 1; }
done
rm -f $T.ctx $T.s
echo "PASS RX2CPP SPHERE v0.27"
"""

TEST_CREDIT = '19 December 2026 (v0.15, v0.16), 23 December 2026 (v0.17), 24 December 2026 (v0.18, v0.19), 25 December 2026 (v0.20), 26 December 2026 (v0.21, v0.22), 27 December 2026 (v0.23, v0.24), 29 December 2026 (v0.25, v0.26), 31 December 2026 (v0.27)'

_LESSONS = len(json.load(open(os.path.join(V6, 'packs', 'rx2cpp', 'corpora', 'rx2cpp.lessons.json')))['records']) + len(LESSONS_ADD)
_CONT = len([r for r in json.load(open(os.path.join(V6, 'packs', 'rx2cpp', 'corpora', 'rx2cpp.continuity.json')))['records']
             if r.get('topic') not in CONTINUITY_DROP]) + len(CONTINUITY_ADD)
_PROV = sum(len(a['provenance']) for a in ARTICLES)

QUALIFICATION = """rx2cpp compiler sphere v0.27 qualification
Date: 2026-12-27
Requires: LLM Gopher v0.22-dev1+
Qualified by: Claude (Opus 5.6). Architecture of rx2cpp: Tom Dyer. Coding of the work it describes: Claude (Opus 5.6).

Baseline: rx2cpp commit """ + BASE + """ (github.com/animatedads/oorexx, oorexx2cpp, branch wip-2026-10-29): the gate and
merge-gate records of """ + GATED + """. Main is """ + MAIN + """, the merge --no-ff of """ + GATED + """ (oorexx2cpp/
byte-identical to """ + GATED + """).
Artifact: """ + AN + """  (git archive --format=zip """ + BASE + """ oorexx2cpp)
SHA-256: """ + SHA + """
Gates of """ + GATED + """ (reference interpreter ooRexx trunk r14482): full regression 146 of 146; ooTest
CATCH 171/172, FINALLY 222/222, THROW 36/37 (test/trunk copies of 2026-12-19); self-build fixed point PASS from the
real path (librx2cppc.so 731 s, native 21 s); pbench2 dumps identical over 162,260 elements,
Debug 40.5 s compiled / 169.7 s interpreted over two rounds (4.19x), Release 1.61x over three; merge gate on """ + MAIN + """ (the library
built from main's tree) """ + MERGE_GATE_TEXT + """.

Objects: sphere, access-policy, """ + str(len(ARTICLES)) + """ articles, 2 corpora (rx2cpp.lessons """ + str(_LESSONS) + """ records, rx2cpp.continuity
""" + str(_CONT) + """ records).
Provenance: """ + str(_PROV) + """ structured entries against the artifact, computed by qualification/build/build.py from the
archive itself (section entries from their headings, row entries from their text); every member present; every line
range inside its member.

Results (LLM Gopher v0.22-dev1 package, fresh LLM_GOPHER_ENV):
- sphere edit validate => VALID (19 objects, 0 problems)
- sphere edit lint     => CLEAN (0 warnings)
- sphere edit package  => PACKAGED
- sphere load rx2cpp --override rx2cpp_sphere_v0.27.zip => ACTIVATED (version 0.27)
- tests/run.sh         => PASS RX2CPP SPHERE v0.27
  (context lists all """ + str(len(ARTICLES)) + """ articles; corpus search FOUND for every term in tests/run.sh)

This qualifies the sphere's structure and searchability against the named artifact. It does not re-run
rx2cpp's own regression; the repository's test scripts and native/build_self.sh remain authoritative.

Autobuild structure test (no Gopher needed): rexx tests/test_sphere.rex => PASS (ids, versions, sections, summary
sizes, provenance pins, corpora, MANIFEST.sha256). Build script and content: qualification/build/ (run as
python3 -I build.py """ + AN + """ <sha256> """ + BASE + """ <outdir> <debug ratio> <release ratio> <merge-gate text>; it
reads the v0.26 sphere package for the carried articles and corpora).
"""
