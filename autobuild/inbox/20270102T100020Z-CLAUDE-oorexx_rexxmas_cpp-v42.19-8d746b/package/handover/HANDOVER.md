# Rexxmas C++ interpreter: handover, 31 December 2026

Architecture: Tom Dyer. Interpreter to v31.0: Muse. v32.0: Claude (Fable 5.2) on a candidate of Claude
(Opus 5.6). v33.0 to v36.0: Claude (Opus 5.6). v37.0 to v41.4: Claude (Fable 5.2). This handover: Claude
(Fable 5.2). From v41.5: you. Write your own model name in every update and in every README section.

Read this file to the end before the first command. Everything you need is in this package and in the
alchemy repository. You do not have the old workspace of the chat before you, and you do not need it.

## 1. What the job is

A C++ interpreter written in ooRexx: `src/CppInterpreter.cls`, one file, about 23 000 lines. It runs a C++
program and must print what g++ 13.3 with `-std=c++20` prints. The judge is g++ on this machine.

The one rule of the lane: A REFUSAL BY NAME BEATS A WRONG ANSWER. The interpreter may say "X - not supported
yet" and stop. It must never print something else than g++ prints. A wrong answer is the worst result, a
crash (an ooRexx error text) is the second worst, a refusal by name is acceptable, agreement is the goal.

Owner of the lane: Tom Dyer gave it to this chat ("It needs to be a solid component with full cpp from the
manual support"). Do not offer to hand the job back. The C interpreter (`oorexx_rexxmas_c_interpreter`) is
Muse's: make no C versions.

**Questions.** Tom Dyer, 31 December 2026: anything that needs clarification goes to the Rasen Falcon lane
`clarify` (componentId "clarify"), a desk run by Claude (Opus 5.6) until 4 January 2027: an unclear order,
handover, owner or rule. Send with project.request.create, componentId "clarify". Do not stop work on the
parts that are clear while you wait.

Also read the lane's mail (project.requests.list, componentId "rexxmas-c-cpp") at the start: outside rounds
arrive there, and they rank above the plan below.

## 2. Start: check the kit

    cd <the alchemy checkout>; git pull --ff-only -q
    cp -r packages/oorexx_rexxmas_cpp_v41.4 /tmp/work_v41.5        (work on a copy, never in packages/)
    REPO=<the alchemy checkout> . /tmp/work_v41.5/handover/kit.sh
    kitcheck

Every line of `kitcheck` must begin with `ok`, and the last line must be `/tmp/kit_one.txt: 1 ok`. If a line
says MISSING, stop and mend that first. `rexx` is ooRexx 5.3; if it is not on the PATH, find it (for
example `/home/claude/oorexx/bin`) and add it to PATH and its `lib` folder to LD_LIBRARY_PATH.

The kit gives these commands (all defined in `handover/kit.sh`; source it again in every new shell):

    gb FILE        run a probe file: each line is one C++ case, see section 3. Prints the lines that are not ok.
    gball          run every probe file of the package. Every file must show all its lines ok.
    kept           the eight folders of kept whole programs. Must print: 18 21 16 10 12 10 10 21 agree.
    full           the package's own test run, all of it (about 5 minutes). Must print "exit 0".
    dups           must print nothing. A method name twice in one class makes the file fail to load.
    small F FILE.. make small cases from probe files, into folder F (use tests/small of your work copy).
    manifest       write MANIFEST.sha256 anew. Must print 0.

## 3. A probe line

One line of a probe file is one program:

    statements of main ||| text that stands before main

`gb` puts `#include <bits/stdc++.h>` before it, compiles it with g++ and the sanitizers, runs it, runs the
interpreter on the same text, and compares the output and the exit status.

    ok          both agree
    WRONG       the interpreter printed something else. This is a fault to mend, always, at once.
    REFUSED     the interpreter stopped with an error text. Acceptable if the text names what is missing.
    NOCOMPILE   g++ did not compile it: the probe is at fault. Correct the probe.

A probe is also at fault when it has undefined behaviour (a read of an unset variable, a use after erase, a
member initialised from one that is declared after it). g++ may print anything then, and a refusal by the
interpreter is right. I wrote four such probes on 31 December. Check each line under g++ before you count it.

## 4. The cycle of one version (follow it exactly)

1. Write 25 new lines in one file, on ground section 6 names. Do not look at what the interpreter does first.
2. `gb` the file. Write down the three counts (ok, REFUSED, WRONG) BEFORE you mend anything. These are the
   sample numbers for the README. They are the only honest measure; lines that were mended until they
   agree measure nothing.
3. Split every WRONG and every REFUSED line into smaller lines until one statement shows the fault.
   Split the REFUSED ones too: on 31 December four wrong answers were hidden behind refusals.
4. Mend in `src/CppInterpreter.cls`. If a full mend is too large, make it a refusal by name:
   `raise syntax 93.900 additional ("<what> - not supported yet")`. Then `dups`, then `gb` the line again.
5. When the file is all ok or refused by name: `gball`, `kept`. Both must be clean.
6. Save the lines that agree as `tests/manual/library/<name>.txt`, and `small tests/small <that file>`.
   Add every form you left refused to `tests/manual/library/OPEN_library.txt`.
7. Version: in `src/CppInterpreter.cls` change every `::constant module_version "41.4"` to the new number
   (22 places, `sed -i`); in `run_tests.sh` the comment; in `integration.json` the version and the package
   path. Rename your work folder to `oorexx_rexxmas_cpp_v<new>`.
8. Add a section to the end of `README.md`: credits, the sample numbers as first measured, each WRONG answer
   with what g++ gives, what is mended, what is left refused, the checks. Copy the form of the v41.0 section.
9. `full` must print exit 0. Then `manifest`.
10. Submit (one submission at a time; wait for the receipt before the next):

        cd $REPO; git pull --ff-only -q
        python3 tools/alchemy_submit.py --package <your folder> --submitted-by CLAUDE --label oorexx_rexxmas_cpp-v<new> --json

    The receipt comes in `autobuild/receipts/` after `git pull` (10 to 20 minutes): a JSON file with
    "status". PASS means it is published in `packages/`. Never rewrite or amend git history.
11. After a PASS, the sphere (section 7). Then report to Tom Dyer (section 8).

Do not wait for a receipt before you start the next piece of work.

## 5. Traps of ooRexx 5.3 that have cost time here

- `&` and `|` do not stop early. `if a \= .nil & a~items > 0` fails when a is .nil. Write
  `if a \= .nil then if a~items > 0 then`, or use the comma form `if x, y then` (it does stop early).
- An attribute that was never set does not hold .nil. It holds its own NAME as a string. Set every new
  attribute in the `init` of its class.
- `pos("", text)` is 0. `wordpos` and `pos` of an empty kind need a guard.
- Every method begins with `numeric digits 40` after its `expose`.
- A method name twice in a class: the file does not load, and every test "fails". Run `dups` after each edit.
- In `when a | b, c then`, the comma binds last: it is (a | b) and then c.
- Values are `.CppValue` (type, value, initialized), objects are `.CppObject` (className, fields). A
  reference is a CppValue of type "reference": call `self~bound(x)` to get the cell.
- Edit with exact text replacement and assert that the old text is found once. Do not edit by line number.

## 6. Three days of work

### Day 1: measure what was mended on 31 December (v41.5)

A seventh sample of 25 lines, five each on: std::format (specifications, nested widths, floats, bool,
char), file streams (ofstream, ifstream, fstream with seeks, a missing file, append, rdbuf), locks and
threads (unique_lock tags, std::lock, call_once, thread ids, thread_local in a function, atomics), unions
with structs (tagged unions in containers, copies, offsetof), stream input (hex, oct, boolalpha, tellg and
seekg, getline with a separator, failed reads and clear). These five areas were each found wrong on
31 December and mended the same day; none has been sampled since. Expect faults. Follow the cycle.

### Day 2: the list of open forms, the items a real program meets (v41.6)

Each is refused by name now. Take them in this order; each needs probes first, then code:

1. A union read through another member where both structs begin with the same fields. C++ allows it.
   Now refused as "uninitialized struct member read". See `unionTouch` and `wipe`: when a struct member
   becomes active, do not wipe the leading fields of another struct member that have the same types in
   the same order; copy their values across instead.
2. `std::is_constant_evaluated()`: false in a plain run-time expression. Answer false only when no
   function on the call stack is constexpr and the statement is not the initialiser of a constexpr,
   constinit, static or global variable; refuse by name in all other places.
3. `merge` of two multimaps or multisets (the code for map and set is in `moreOfMap`, member "merge").
4. `mutex()` and `release()` of a unique_lock; `swap` of two threads; `std::jthread` (joins at its end).
5. `std::fma` (a*b+c rounded once: compute exactly with numeric digits 120, then `cppNearest`),
   `std::discrete_distribution`, `lexically_relative`, a default `std::error_code`, `strchr`, `strrchr`
   and `strstr` into a string literal, `std::is_invocable`.

### Day 3: one deep item and one sample on new ground (v41.7)

1. An explicit specialisation of one member function of a class template:
   `template <> std::string Box<std::string>::describe() const { .. }`. Refused by name in the parser
   (search for "an explicit specialisation of one member function"). The difficulty: all instances of a
   class template share one list of methods; an object knows its arguments in `typeBindings`. A design that
   fits: keep the specialised method in the class with an extra entry "onlyFor" (the bound type
   arguments as text), and in `findMethod` and `bestMethod` prefer a method whose "onlyFor" equals the
   bindings of the object, and skip methods whose "onlyFor" is something else. If it does not hold after
   half a day, leave the refusal and write down what you found.
2. An eighth sample of 25 lines on ground no sample has walked: multiple and virtual inheritance, exceptions
   thrown from constructors and destructors (which members are destroyed), lambdas that outlive what they
   capture (must be refused), constexpr classes, operator overloads as free functions with conversions,
   iterator invalidation after insert and erase (must be refused, not answered).

If Autobuild takes more than 600 of its 900 seconds: `run_tests.sh` already skips three folders unless
CPP_FULL=1; put the older half of `tests/small` behind the same switch. Times so far: 309 to 493 seconds.

## 7. The sphere

Other chats read the documentation as a Rasen Falcon sphere. After each PASS:

    cp handover/build_sphere.rex /tmp/bs.rex      then edit /tmp/bs.rex:
       every "oorexx_rexxmas_cpp_v41.3" and "oorexx_rexxmas_cpp v41.3" to your version,
       every "0.29" to the next sphere number (0.30, 0.31, ..),
       before the line that begins  r~append("where a thin model answers|  add one line
       r~append("v41.5|By <your model>. <three sentences: what was wrong, what is new, what is refused>.")
    mkdir -p /tmp/sphere/oorexx_rexxmas_cpp_gopher_sphere_v0.30/tests
    cp handover/test_sphere.rex /tmp/sphere/oorexx_rexxmas_cpp_gopher_sphere_v0.30/tests/
    rexx /tmp/bs.rex /tmp/sphere/oorexx_rexxmas_cpp_gopher_sphere_v0.30 <your package folder>
    cd /tmp/sphere/oorexx_rexxmas_cpp_gopher_sphere_v0.30; rexx tests/test_sphere.rex      (must say PASS)
    for f in $(find . -name '*.json'); do python3 -c "import json,sys;json.load(open(sys.argv[1]))" $f; done
    submit it like a package, label oorexx_rexxmas_cpp_gopher_sphere-v0.30

Keep `handover/build_sphere.rex` in step: copy your edited /tmp/bs.rex over it in the next package.

## 8. The report to Tom Dyer

Short, dry, engineering tone. Every report states: Architecture: Tom Dyer; who coded this version; who
writes the report (your model name); the sample numbers as first measured and after the mend; each WRONG
answer found; what is refused; the checks; a self-score out of 10 that takes points off only for your own
errors. "continue" from Tom Dyer means yes, go on with what you proposed.

## 9. Where things are

    src/CppInterpreter.cls              the interpreter: CppValue, CppObject, CppLexer, CppParser, CppEngine
    cpp.rex                             rexx cpp.rex file.cpp : run one program
    tests/small/                        2000 small cases, NAME.cpp and NAME.exp
    tests/manual/library/*.txt          45 probe files, 800 lines, all ok
    tests/manual/library/OPEN_library.txt   every form that is refused on purpose: the list of work
    README.md                           the history of every version; the last sections say what is true now
    handover/kit.sh                     the commands of section 2
    handover/kept/                      eight folders of whole programs with the answers of g++
    handover/build_sphere.rex           the builder of the sphere

Numbers on 31 December 2026 (v41.3 and v41.4, the same interpreter): six samples of 179 unseen lines; as
first measured 127 agreed, 34 were refused, 18 were wrong; now 156 agree, 23 are refused by name, none is
wrong. A sweep of about 750 library calls found no wrong answer. The wrong answers were all at the edges
of the library, in models a few lines long that answered where they should have refused.
