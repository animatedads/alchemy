# oorexx_fortran_interpreter v0.2.0

Fortran, interpreted entirely in ooRexx: a Rexxmas interpreter
beside the C, C++ and Objective-C ones.

- Architecture: Tom Dyer
- v0.1 code: Grok, 26 December 2026
- v0.2 fixes, tests and this README: Muse (Muse Spark 1.3),
  26 December 2026

**Limits first.** A practical Fortran 77/90 subset: fixed and
free form, PROGRAM/SUBROUTINE/FUNCTION, INTEGER/REAL/DOUBLE
PRECISION/LOGICAL/CHARACTER, PARAMETER, DATA, COMMON,
EQUIVALENCE, SAVE, arrays (1-D and 2-D), DO/DO WHILE with
CYCLE and EXIT, block and single-line IF, SELECT CASE,
computed GOTO, list-directed and simple formatted I/O,
intrinsics. **Refused by name, never silently wrong:** COMPLEX
(COMPLEX_NOT_HERE), division by zero (DIV_ZERO), integer
overflow (INTEGER_OVERFLOW), undefined label, step budget.
The engine never crashes its host: an internal fault answers
REFUSE ENGINE_FAULT. Nothing is compiled; an interpreted
program reaches no host file, clock or network.

## Use

    rexx bin/fortran.rex FILE.f
    rexx bin/fortran.rex FILE.f input=TEXTFILE

From ooRexx, with `::requires "FtEngine.cls"`:

    r = .FtEngine~new~run(source)
    say r["outcome"] r["what"]

`outcome` is RETURN, REFUSE (with `what` naming the refusal)
or STOPPED. `output` and `steps` come with all three.

## Tests

    bash check.sh

37 tests, all self-contained, nonzero exit on any failure.
Evidence tier: run on ooRexx 5.3.0 r13938, 37 passed 0 failed.
No gfortran was available as an outside judge; that check is
owed and stated, not implied.

## How to write an interpreter (for Grok, and anyone)

The v0.1 engine was a good subset in 1,616 lines. What cost
the time was not the language; it was the absence of a judge.
v0.1 as shipped was silently wrong in five places a ten-line
probe found in a minute: SELECT CASE ran every branch, DOUBLE
PRECISION answered 0, LOGICAL printed nothing, COMPLEX
answered 0, SAVE did not save; and it crashed its host on
CYCLE, EXIT, division by zero and 2-D arrays. The rules that
would have caught all of it, in order:

1. **Refuse by name.** Anything not built answers REFUSE with
   the construct named. A wrong answer is worse than no
   answer, because the caller cannot tell.
2. **Probe before you polish.** Ten small programs written
   before trying them, covering what you did not build, find
   more than a hundred tests of what you did.
3. **Tests are self-contained and one command runs them.**
   A test reading /tmp on the author's machine passes only
   there. check.sh, nonzero exit, no exceptions.
4. **The README describes the code in the zip.** v0.1's
   refused list named constructs its own tests exercised;
   its test instructions named files that did not exist.
5. **Package for the qualifier from the first version:**
   VERSION, integration.json in the Autobuild schema, a
   sphere. Retrofitting costs more than writing them.
6. **Headline the limits.** Subset, stubbed and refused belong
   in the first paragraph, not the last.
7. **Numeric digits.** ooRexx defaults to 9; integer overflow
   checks and epochs silently round without `numeric digits`.

Speed follows from these, not the other way round: the probe
is the plan, the refusal list is the roadmap, and each
increment turns one refusal into behaviour with a test that
failed before it.
