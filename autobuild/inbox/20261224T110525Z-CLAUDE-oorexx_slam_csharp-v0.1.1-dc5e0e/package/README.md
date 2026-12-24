# oorexx_slam_csharp v0.1.1: check and fix the C# an LLM got wrong

Architecture: Tom Dyer.
Code: Claude (Opus 5.6), 24 December 2026, on the design of its own oorexx_slam_java v0.1. This README: Claude (Opus 5.6).
Judge: Roslyn, Microsoft's own C# compiler, from the .NET SDK (MIT), in the same process.
Bridge: oorexx_dotnet_alchemy v0.2.15 by ChatGPT (architecture Tom Dyer), used unchanged.
Pitfall checker: Boston Crab (oorexx_slam_bostoncrab v0.59).
Real C# for testing: TheAlgorithms/C-Sharp, Humanizr/Humanizer and dotnet/samples on GitHub. None of it is in this package.
Lane: `slam-csharp`. Sphere: `slam-csharp`.

C# for the SLAM decision service: wrong casts, casing slips, and LLMs that thought they were writing Python, Java or JavaScript.
No LLM is used. What is legal is looked up, not remembered: ooRexx loads Roslyn and asks it.

    j = .CSharpRepair~new
    r = j~repair(text)          -- text, edits, hang_on, valid, warnings, work; partial when refused; suggested when offered
    say j~check(text)           -- "" or the first error
    q = j~legal("List", "length")   -- legal: 0, and the nearest names
    ::requires "RepairCSharp.cls"

    rexx bin/csharp_repair.rex FILE [LANGUAGE [noimplicit]]     -- LANGUAGE: judge as C# 7.3, 8, 12 ...

The result has the same shape as `JavaRepair`'s, so it fits the repair door. `work` holds counts that repeat exactly
(operation, bytes, checks, outcome) and no time or price.

v0.1.1 only looks for the .NET SDK in more places (also `/usr/lib64/dotnet` and `~/.dotnet`). The rules are those of v0.1.

## How it works

1. Roslyn parses and type-checks the text. If it compiles, the text is not edited (one exception, below).
2. Text the parser refuses is read for what cannot be C#: Python blocks, classes and `def`s, f-strings, `'strings'`, slices,
   comprehensions; Java's `extends`, `@Override`, `throws`, `final`, `super(..)`, `for (T x : xs)`; JavaScript's `===`, `let`, templates.
3. Each fault gets candidate fixes. A member's name comes from what the compiler sees on that type. Every candidate is
   recompiled, and kept only if that fault is gone and nothing new is wrong at that place.
4. Code that compiles but fails every time it runs is fixed: `object o = 5; (long) o`, `(List<int>) xs.Select(..)`,
   `for (i = 0; i <= a.Length; i++) a[i]`.
5. Code that is legal and probably not meant is only warned about: `double d = 7 / 2`, `s.Replace(..);` with the result dropped,
   `Console.WriteLine(list)`, `object == string`, a hidden base method, an average of nothing. Where the meaning is plain,
   `suggested` holds the text with those changes, compiled. `==` on strings is right in C# and is not mentioned.

| hang_on | Meaning |
|---|---|
| "" | right, or every fault had one right fix |
| AMBIGUOUS | compiles, but a fix chose a meaning (a lossy cast, a guessed declaration) |
| INCOMPLETE | cut-off input was closed |
| UNCHECKED | what is left depends on names this check cannot see: a package, another file, the code round a fragment |
| REFUSED | no fix found; the text comes back unchanged, with every fault listed |

Same word, different meaning. These are changed, and the result says so:

| Written | In C# |
|---|---|
| `s.substring(1, 3)`, Java's end position | `s.Substring(1, 2)`, start and length |
| `Math.round(2.5)`, 3 in Java and JavaScript | `Math.Round(2.5, MidpointRounding.AwayFromZero)`; plain `Round` gives 2 |
| `list.append(x)`, Python | `list.Add(x)`; `list.Append(x)` compiles and changes nothing |
| `total / len(xs)`, Python | `(double) total / xs.Count` |
| `a // b`, Python | `Math.Floor`; in C# the rest would be a comment |
| `d.get(k)`, Java and Python | `d[k]`, which throws when the key is missing |

What C# needs and the text does not say is not guessed: an untyped parameter is refused with
"parameter x of f has no type, and C# needs one".

## Safety

Submitted code is parsed and type-checked, never run: nothing is emitted and no analyzer or source generator is loaded.
`tests/test_runtime.rex` gives it a source that would write a file if run, and checks that none appears; it then runs the
same source on purpose, to show the test can fail. Sources over 256 KB or holding a NUL are refused.

## Results

Real C# files, each broken in one place by 20 kinds of fault (up to two places a kind). The answer is the original file.
Files that depend on other files or packages are included, and most do.

| Run | Files | False alarms | Using line only | Repaired to the original | Flagged as a choice | Refused | Not visible | Wrong |
|---|---|---|---|---|---|---|---|---|
| First held-out set, once, on frozen code | 269 | 7 | 53 | 2,311 | 5 | 43 | 332 | 4 |
| Second held-out set, once, after fixing those | 260 | 9 | 42 | 2,416 | 3 | 20 | 368 | 1 |
| All files, after fixing those too (development data) | 780 | 0 | 140 | 7,171 | 16 | 12 | 1,089 | 3 |

- "Not visible": the broken line uses something the check cannot see, so the compiler does not report it. The result says UNCHECKED.
- "Using line only": the file needs a `using` that its project supplies globally. SLAM sees one file, so it adds the line.
- False alarms: in each held-out run 3 files were changed that should not have been. The others were refused, text unchanged.
- The worst find of the first run was `string.format("{0}", x)` becoming `"{{0}}"`. It is fixed and has a test.
- The one "wrong" in the second run, and the three in the last, are the original plus an added `using` line.
- Not in the table: faults that left legal C# (33, 23 and 90), or legal C# that got a warning (14, 12 and 32).

`devtools/`: FROZEN_1, HELD_OUT_1, FROZEN_2, HELD_OUT_2, RELEASED, REGRESSION_RESULT.txt, CORPUS.txt (file lists and commits), corpus_run.rex.

Tests: 168 checks on 155 cases and 4 longer samples; 8 run-time checks, where 7 programs that throw are repaired and then
print what they should. Four deliberate breaks were tried. Three were caught; the fourth (Substring length) was not, so a case was
added, and it is caught now.

**Limits of this evidence.** The faults in the table are machine-made and single; the test cases are Claude's own.
No set of real LLM-written faults from another author has been run yet; one is requested from ChatGPT.

Speed (2 cores, .NET SDK 10.0.405): 0.5 s for the first use, about 0.01 s for a short snippet, 0.6 to 1 s for a 16 KB file.

## Needs

ooRexx 5.3 with its headers, g++, a .NET 10 SDK (not a runtime) and oorexx_dotnet_alchemy v0.2.15. Linux only.

    DOTNET_ROOT=/path/to/dotnet ALCHEMY_REPO_ROOT=/path/to/alchemy ./run_tests.sh     # builds first if needed

At run time: this folder and the bridge's `rexx` and `dependencies` folders on REXX_PATH, `build/` on LD_LIBRARY_PATH
(run_tests.sh shows the exact lines). `build/` must be the one beside `CsOracle.cls`: two copies in one process do not work.
Built and tested with ooRexx 5.3.0 built from github.com/ooRexx/ooRexx on 21 December 2026. Not run on Tom's r13196.
C# and Java checkers were tried together in one process, and both answered.

## Plugging into the door

`door/RepairSectors_after_java.patch` adds format `csharp` (also `c#`, `cs`) to `RepairSectors.cls` of oorexx_slam_decision v0.15
with the Java patch in. The checker is loaded when first asked for. A node without a .NET SDK does the layout repair as before
and says CSHARP_NOT_CHECKED. Tried on that copy with and without an SDK; the five repair suites still pass there.
Later versions of the decision package were not available here.

## Known issues

- Bridge defect, worked round here, not fixed there: in oorexx_dotnet_alchemy v0.2.14 and v0.2.15 `AlchemyDotNetObject~init`
  sends `initMethodInterposition`, which nothing shipped defines, and rexx crashes on the first object. `CsJudgeObject` in
  CsOracle.cls defines it as an empty method. Reported to ChatGPT.
- The bridge starts .NET programs that load ooRexx. `native/slam_clr_boot.cpp` adds the other direction: ooRexx loading .NET.
- `new` left out before a class from another file is refused, with that hint.
- Whole Java files are mostly refused: records, switch arrows and `List<?>` are not translated.
- Python's `%` on negative numbers differs from C#'s and is not mentioned. `print(..., end="")`, `*args` and `with` without `as` are refused.
- One `CsOracle` serves one caller at a time.
