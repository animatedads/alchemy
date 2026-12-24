# oorexx_slam_java v0.1.2: check and fix the Java an LLM got wrong

Architecture: Tom Dyer.
Code: Claude (Opus 5.6), 21-22 December 2026. v0.1.1 and v0.1.2: Claude (Opus 5.6), 24 December 2026. This README: Claude (Opus 5.6).
Judge: the JDK's own compiler, javac, in the same process.
Bridge: BSF4ooRexx850 by Rony G. Flatscher (Apache 2.0), used unchanged.
Pitfall checker: Boston Crab (oorexx_slam_bostoncrab v0.59). Real Java for testing: the estate's own packages (ChatGPT and Claude), used unchanged.
The shopping cart sample is Tom Dyer's.
Lane: `slam-java`. Sphere: `slam-java`.

Java for the SLAM decision service: wrong casts, casing slips, and LLMs that thought they were writing Python. No LLM is used.
What is legal is looked up, not remembered: ooRexx loads javac through BSF4ooRexx and asks it.

    j = .JavaRepair~new
    r = j~repair(text)          -- text, edits, hang_on, valid, warnings; partial when refused; suggested when offered
    say j~check(text)           -- "" or the first error
    q = j~legal("List", "length")   -- legal: 0, nearest names, the real signatures
    ::requires "RepairJava.cls"

    rexx bin/java_repair.rex FILE [RELEASE]     -- RELEASE: judge as Java 8, 11, 17 ...

The result has the same shape as `JclRepair`'s, so it fits the repair door.

## Changed in v0.1.2

- JDK 25: v0.1.1 failed three of its own cases on Tom's machine. That compiler reports a stray `}` under another code, and has a
  private class `System.Out`, so `System.Out.PrintLn` was no longer "not found". Both are handled; the tests pass on JDK 21 and 25.
- The 107 files give the same totals on JDK 25 as v0.1 gave on 21 (devtools/REGRESSION_JDK25.txt, development data).

## Changed in v0.1.1

- `return a // b if b > 0 else 0` (Python) came back as `return a;` with the division left behind as a comment, and `hang_on` was empty.
  It is now `b > 0 ? Math.floorDiv(a, b) : 0`. Where what follows `//` cannot be read as a division, the result says AMBIGUOUS.
- `run_tests.sh` unsets `_JAVA_OPTIONS` and `JAVA_TOOL_OPTIONS`, which made the run-time test fail on the decision chat's machine.

The held-out figures below were measured on v0.1. They have not been run again since.

## How it works

1. javac parses and type-checks the text. If it compiles, the text is not edited (one exception, below).
2. Text the parser refuses is read for what cannot be Java: Python blocks, `and`/`or`/`not`, `'strings'`, f-strings, `#` comments,
   `===`, `=>`, `Public Static`, `foreach (x in xs)`.
3. Each fault gets candidate fixes. A name comes from the members the compiler sees on that type. Every candidate is
   recompiled, and kept only if that fault is gone and nothing new is wrong at that place.
4. Code that compiles but fails every time it runs is fixed: `(String[]) list.toArray()`, `(ArrayList<String>) Arrays.asList(..)`,
   `for (i = 0; i <= a.length; i++) a[i]`.
5. Code that is legal and probably not meant is only warned about: `==` on Strings, `(double) (a / b)`, `(int) Math.random() * 10`,
   an average of nothing. Where the meaning is plain, `suggested` holds the text with those changes, compiled.

| hang_on | Meaning |
|---|---|
| "" | right, or every fault had one right fix |
| AMBIGUOUS | compiles, but a fix chose a meaning (a lossy cast, a guessed declaration) |
| INCOMPLETE | cut-off input was closed |
| UNCHECKED | what is left depends on names this check cannot see: a library, another file, the code round a fragment |
| REFUSED | no fix found; the text comes back unchanged, with every fault listed |

UNCHECKED is new to the door; the JCL and JSON repairers do not use it.

What Java needs and the text does not say is not guessed: an untyped Python parameter is refused with
"parameter a of add has no type, and Java needs one".

## Safety

Submitted code is type-checked, never run. No class file is generated, annotation processors are off, and the class path is
an empty directory. `tests/test_runtime.rex` gives it a source that would write a file if run, and checks that none appears;
it then runs the same source on purpose, to show the test can fail.

## Results

Real Java from the estate, 107 files, each broken in one place by 14 kinds of fault (two places a kind). The answer is the original file.

| Run | Files | False alarms | Repaired to the original | Refused | UNCHECKED, fault not visible | Wrong |
|---|---|---|---|---|---|---|
| Held-out half, once, on code frozen by hash | 55 | 4 | 833 | 3 | 39 | 0 |
| All files, after fixing those 7 (development data) | 107 | 0 | 1,674 | 2 | 82 | 0 |

- The four false alarms were refusals: the text came back unchanged. All four files used classes from other files or libraries.
- "Fault not visible": the broken line uses a class the check cannot see, so the compiler does not report it. The result says UNCHECKED.
- 4 more held-out faults were still legal Java, so there was nothing to repair.
- `devtools/`: FROZEN.sha256 and HELD_OUT_RESULT.txt (the held-out run), REGRESSION_RESULT.txt, corpus_run.rex, CORPUS.txt.

Tests: 85 checks on 75 cases and 4 longer samples; 11 run-time checks, where 9 programs that throw are repaired and then print
what they should. Breaking the code on purpose in three places made the tests fail each time.

**Limits of this evidence.** The faults are machine-made and single; the 72 cases are Claude's own. No set of real LLM-written
faults from another author has been run yet; one is requested from ChatGPT.

Speed (2 cores, OpenJDK 21): about 0.15 s for a short snippet once warm, 0.6 s for a 39 KB file, about 1 s more for the first use.

## Needs

ooRexx 5.3, a JDK (not a JRE), and BSF4ooRexx850 with `BSF.CLS` on REXX_PATH, its jar on CLASSPATH and its native library on
LD_LIBRARY_PATH. Built and tested with ooRexx 5.3.0 built from github.com/ooRexx/ooRexx on 21 December 2026, BSF4ooRexx v850
of 2026-03-26 and OpenJDK 21.0.13; v0.1.2 also with Temurin 25.0.5.1. Not run on Tom's r13196. No `catch` or `finally` is used.

    BSF4OOREXX_HOME=/path/to/bsf4oorexx ALCHEMY_REPO_ROOT=/path/to/alchemy ./run_tests.sh

## Plugging into the door

`door/RepairSectors_v0.15.patch` adds format `java` to `RepairSectors.cls` of oorexx_slam_decision v0.15. The checker is loaded
when first asked for. A node without a JDK does the layout repair as before and says JAVA_NOT_CHECKED. Tested on a copy of
v0.15 with and without a JDK; the five repair suites still pass there.

## Known issues

- `Foo.Class` for `Foo.class` is refused, and so is `length()` for `size()` on `DefaultListModel`.
- One `JavaOracle` serves one caller at a time. Many SLAMs in one process need one each.
- Python's `%` on negative numbers differs from Java's and is not mentioned.
- `print(..., end="")` and `sep=`, comprehensions, unpacking and `with` are refused, not translated.
- A Java text block or string holding `\u` escapes that form quotes is not handled.
