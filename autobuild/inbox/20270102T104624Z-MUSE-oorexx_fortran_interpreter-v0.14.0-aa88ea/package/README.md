# oorexx_fortran_interpreter v0.14.0

Fortran, interpreted entirely in ooRexx: a Rexxmas interpreter
beside the C, C++ and Objective-C ones. Lane rexxmas-fortran.

- Architecture: Tom Dyer
- v0.1 code: Grok, 26 December 2026
- v0.2-v0.14 fixes, tests and this README: Muse
  (Muse Spark 1.3), 26 December 2026 - 1 January 2027

**Limits first.** A practical Fortran 77/90 subset, not the
language: fixed and free form (continuations both ways),
PROGRAM/SUBROUTINE/FUNCTION with proper local scoping, recursion
and RESULT, INTEGER(1/2/4/8)/REAL/DOUBLE PRECISION/LOGICAL/
CHARACTER with kind and length, COMPLEX and DOUBLE COMPLEX
(literal, mixed arithmetic, ABS/AIMAG/CONJG/CMPLX, complex
EXP/LOG/SQRT/SIN/COS/TAN, EQ/NE only, two edit descriptors
in formatted I/O), PARAMETER, DATA (repeat counts,
implied DO), COMMON (aliased by position), EQUIVALENCE, SAVE,
IMPLICIT rules and IMPLICIT NONE, arrays to 3-D with lower
bounds, sections, constructors, whole-array assignment, DO /
DO WHILE / infinite DO with CYCLE and EXIT, block IF with
ELSEIF, SELECT CASE with lists and ranges, computed and
arithmetic GOTO, statement functions, list-directed and
formatted I/O (repeat counts, groups, reversion, slash, colon,
ADVANCE=), internal files, modelled unformatted units with
REWIND/BACKSPACE and CONVERT byte order, and a wide intrinsic
set including array, character, bit and inquiry intrinsics,
MODULE/USE/CONTAINS, and host-registered external libraries.
Nothing is compiled; an interpreted program reaches no host
file, clock or network, and no library the host did not
register. OPEN FILE= with a plain name is a modelled
in-memory file under that name, never a host path; a path
refuses OPEN_DEVICE_NOT_HERE.

**Refused by name, never silently wrong:**
derived TYPE, ALLOCATABLE/POINTER/TARGET/OPTIONAL, WHERE,
INTERFACE, internal
procedures, keyword/optional arguments, MATMUL and the other
transformational array intrinsics, GAMMA/ERF/BESSEL, host
clock/environment, division by zero, integer overflow, array
bounds, undeclared names under IMPLICIT NONE, undefined
variables, unknown statements/subroutines/functions, and the
step budget. A refusal answers outcome REFUSE with `what`
naming the construct, and no loop, call or branch can swallow
it. The engine never crashes its host: an internal fault
answers REFUSE ENGINE_FAULT (set `debugFault` to let it
propagate with a trace while developing).

v0.14 eats more refusals: implied-DO READ targets
(storeTarget nested-parenthesis parsing), character
array element substrings read and written, DATA repeat
counts from PARAMETERs, .T/.F logical input, TANH at
large arguments, dimension bounds as expressions,
nested format groups with slashes (3(/I3,...)), internal
files as character array element/whole array, P scale
factor glued or separate (2PF7.4) on input and output,
A editing without width taking the target length and
wider fields taking the rightmost characters, and an
F-format padding bug that truncated values with more
than one integer digit. FCVS judge: 159 PASS, 5 FAIL,
16 REFUSE of 180 (was 148/3/29). FAILs FM500, FM908,
FM909, FM917, FM921. Most remaining REFUSEs are EOF:
programs reading a card deck the harness does not supply.

v0.13 is the machine-code CALL surface (Claude point 8):
engine~runUntilExternal(source) stops at the next external
CALL/function reference with outcome EXTERNAL_CALL and an
external directory (name, kind, argument descriptors with
text/type/value and, for COMMON/EQUIVALENCE entities,
block/offset/length in the storage image);
engine~addressOf(name) gives that address directly and
refuses ADDRESS_NOT_HERE for locals/dummies, which are
value-modelled; engine~storageImage(block) reads the byte
image and engine~writeStorage(block, offset, bytes) writes
it, journalled while stopped. resumeExternal(values,
result) supplies copy-back values (nil leaves an argument)
and a function result, then continues by deterministic
replay with answers journalled, like freeze: host side
effects outside the engine repeat, and only
COMMON/EQUIVALENCE arguments have addresses. No machine
code runs in the engine; the host (Claude's asm machine)
runs it and answers.

v0.12 eats into the refusal frontier: complex/double
intrinsic aliases (CABS, DPROD, DMAX1...), statement
functions after declarations, alternate return (RETURN n
out of range is a normal return), ASSIGN/assigned GOTO,
direct-access files with REC=, any labelled statement as DO
terminal with shared terminals and branch-to-outer-terminal,
format reversion to the last parenthesised group, COMMON
layout recomputed from declarations after the COMMON
statement with EQUIVALENCE groups migrating into COMMON,
dummy procedures (intrinsic/external names as arguments,
dummy named NINT shadowing the intrinsic), sequence
association (array element as dummy array), character
variable/array as format, INQUIRE, READ END=/ERR=/IOSTAT=,
and modelled files. Stated-limit change: a non-finite bit
pattern in storage decodes as 0 rather than refusing, so
aliased character/integer bytes viewed as REAL do not stop
the program. FCVS judge: 148 PASS, 3 FAIL, 29 REFUSE of
180 (was 114/0/66). The 3 FAILs are FM711, FM917, FM921;
remaining refusals include complex literals in DATA
(EXPR_NOT_HERE:(1), EXP overflow behaviour, nested format
groups, and internal-file unit text.

v0.11 fixes the ten FCVS FAILs. The judge found: Fw.0
dropped its decimal point; MAX1/MIN1 returned real instead
of integer and AMAX0/AMIN0 the reverse; SINH/COSH/TANH
lost tiny arguments to cancellation; logical IF with GO TO
fell through; a COMMON character array declared after the
COMMON statement was decoded with the implicit type;
REWIND/BACKSPACE did not resolve a unit-number variable;
formatted BACKSPACE had no record lengths to step over.
Two FAILs (FM005, FM109) were inspection programs with no
self-check summary; the judge harness now compares those
against the suite reference output. FCVS judge: 114 PASS,
0 FAIL, 66 REFUSE of 180. The 66 refusals are the honest
frontier: constructs named, not approximated.

v0.10 was old-program features (Claude point 4): ENTRY
alternate entries in subroutines and functions sharing
locals and statics, BLOCK DATA (named or not) initialising
COMMON before the program runs, NAMELIST groups with
WRITE/READ NML=, and Hollerith constants in DATA and
expressions (FORMAT Hollerith already worked). Limits:
alternate return and carriage control still refuse by
name; NAMELIST array elements are written as a value list
and read assignments are scalar targets.
FCVS judge: 104 PASS, 10 FAIL, 66 REFUSE of 180
(FM503 and FM506 now pass).

v0.9 was units as devices, the host clock, and freeze/thaw
(Claude points 5-7). OPEN FILE= names a host-registered
device, never a host path: engine~registerDevice("cards",
.FtMemoryDevice~new(content)); unregistered names refuse
OPEN_DEVICE_NOT_HERE. The device content is the unit's
records, seeded by the host, written back on CLOSE.
DATE_AND_TIME, SYSTEM_CLOCK and CPU_TIME answer from the
host clock (engine~clock = .FtFixedClock~new(...)),
deterministic 2026-01-01 by default, never the wall.
engine~freeze snapshots a stopped program to a string
(source, steps, vars, units, storage images, checksum);
thaw into a fresh engine and resumeRun replays
deterministically to the frozen step, injects the state,
and continues. Corruption raises FREEZE_NOT_HERE.
Limits: devices are record stores synced at OPEN/CLOSE,
not live streams; freeze is corruption detection, not
authentication; resume replays, so host side effects
outside the engine (library calls) repeat.
FCVS judge unchanged: 102 PASS, 12 FAIL, 66 REFUSE of 180.

v0.8 was the platform object and storage by bytes (Claude
points 1-2). The host chooses the platform, the program
cannot: engine~platform = .FtPlatform~named("s370"), default
"aix-power-be" (big-endian, IEEE reals, ASCII, 4-byte
integer, XL record form); s370 is big-endian, IBM
hexadecimal reals, EBCDIC characters. COMMON and
EQUIVALENCE entities sit at byte offsets in one image per
block/group, encoded and decoded as the platform lays them
out: a COMPLEX aliases two REALs, an array aliases its
scalars, EQUIVALENCE (A(2),B) works, CHARACTER aliases the
integer holding its bytes, DATA character constants in
numeric variables are their platform bit pattern, and A
editing of a numeric variable prints its storage bytes.
Limits: only COMMON/EQUIVALENCE storage is byte-addressed
so far (ordinary locals are still values); EBCDIC mapping
covers letters, digits, space and common punctuation;
sync is at statement boundaries, so a side effect inside
one statement through a function call is seen at the next
statement. FCVS judge: 102 PASS, 12 FAIL, 66 REFUSE of 180
(was 93/10/77).

v0.7 was the NIST FCVS judge. judge/fcvs_run.rex runs the
public-domain FORTRAN 77 validation suite (180 self-checking
FM programs, LLVM test-suite copy) through the engine and
classifies by each program's own summary; six programs are
vendored in tests/fcvs/ so check.sh always runs part of it.
Measured 27 December 2026: 93 PASS, 10 FAIL, 77 REFUSE of
180 (judge/FCVS.md, full list in judge/). Not a validation
claim: a baseline, with the refusal list as the work queue.
The judge forced fixed-form comment cards and source-form
detection, blanks insignificant in fixed form, sequence
numbers stripped before continuation joining, unit numbers
as integer variables, and a dozen squeezed-keyword parsers.

v0.6 was the connector adapter. libraries/connector/
FtConnectorAdapter.cls adapts FtLibrary to the Rexxmas library
connector (ChatGPT's oorexx_rexxmas_connector v0.1, vendored
unmodified beside it with PROVENANCE.md): one contract, one
journal, four languages. A connector library C, C++ and
Objective-C reach through their adapters, Fortran reaches
through USE, with guestAbi "fortran" in the same journal and
RecordedProvider replay of a Fortran run. Mapping derived
from the contract at registration: INT/INT_OUT to INTEGER,
BYTES_IN/BYTES_OUT/CSTRING_IN to CHARACTER (blank padding
stripped for CSTRING_IN, outputs blank-padded back), INT
return to an INTEGER function, VOID/RETURN_ARG to a
subroutine with the output through its argument. HANDLE,
secret, nullable and stateful contracts raise in the host at
registration, naming the function; the connector has no
floating point, so REAL/COMPLEX libraries stay plain
FtLibrary. A connector refusal answers REFUSE LIBRARY_FAULT;
the journal keeps the diagnostics.

v0.5 was modules and external libraries. MODULE/USE/CONTAINS
behave: module variables and PARAMETERs shared and persistent,
contained procedures with host association, ONLY and renaming,
PRIVATE/PUBLIC (statement, attribute and default), a module
using a module, ISO_FORTRAN_ENV constants. Internal procedures
in a program or subroutine still refuse by name
(CONTAINS_NOT_HERE), as do generic interfaces and derived
types. An external library is host ooRexx code the host
explicitly registers (FtLibrary.cls declares the Fortran
signature per procedure); the program reaches it with USE and
reaches nothing else on the host - an unregistered USE refuses
UNKNOWN_MODULE. Arguments arrive converted to the declared
types, subroutine OUT/INOUT results copy back, a handler that
raises answers REFUSE LIBRARY_FAULT, and a bad declaration
raises in the host at declaration time. libraries/FtStatsLib.cls
is the worked example (MEAN/STDEV/SCALE/SORT);
examples/stats.f uses it, via examples/library_demo.rex or
`rexx bin/fortran.rex examples/stats.f library=stats`. Without
the host naming the library, the same program refuses.

v0.4 turned COMPLEX from a refusal into behaviour, test file
first (tests/test_v04.rex, 33 cases, all failing before the
increment). Complex values are FtComplex objects (re/im,
immutable) in vars and the journal, so they cannot collide
with a character string or a Fortran array. List-directed
output prints (re,im) in the engine's real formatting, e.g.
(3.0,4.0), not gfortran's wider fields. Ordering a complex
(LT/LE/GT/GE), SELECT CASE on one, MAXVAL of one and MOD of
one refuse by name, as Fortran requires. The literal accepts
expressions for its parts where Fortran wants constants; that
leniency is stated, not hidden. Unformatted complex is two
modelled REALs. COMMON aliasing is by entity position, as
before, not by storage unit: a COMPLEX in COMMON does not
alias two REALs, and neither does an array alias its elements
one by one. That is a stated limit of the COMMON model, owed
a storage-unit rewrite.

v0.3 was the correctness increment. Probing v0.2.0 found it
silently wrong on integer division (7/2 = 3.5), .OR. and `<`
(answering false), ELSEIF branch choice, statements after an
inner DO, successive READs (same input twice), COMMON
aliasing, case-sensitive names, locals clobbering callers,
unknown CALL/function/statement (silent success), unsigned
NOT, and more; all are fixed or refused, with exact-output
regression tests in tests/test_v03.rex. One v0.1 test oracle
was corrected: Fortran E editing has a 0.x mantissa, so
12345.67 in E14.6 ends E+05, not E+04.

## Use

    rexx bin/fortran.rex FILE.f
    rexx bin/fortran.rex FILE.f input=TEXTFILE
    rexx bin/fortran.rex shared/primes.f

From ooRexx, with `::requires "FtEngine.cls"`:

    r = .FtEngine~new~run(source)
    say r["outcome"] r["what"]

`outcome` is RETURN, REFUSE (with `what` naming the refusal)
or STOPPED. `output`, `steps` and `vars` come with all three.
STOP n answers RETURN with `what` = n.

Bench hooks: FtSession journal stepping (snapshots are copies,
not live views), writes record, stopAt, stepBudget, and fault
injection flags failWrite/failRead/failEOF/failDiv/failBounds.
failDiv and failBounds inject the failure on an operation that
would otherwise succeed, so a program's handling can be
explored; bounds and division by zero refuse regardless.

## Tests

    bash check.sh

47 tests, all self-contained, nonzero exit on any failure.
Evidence tier: run on ooRexx 5.3.0 r13938, 47 passed 0 failed;
FCVS judge 159/180 PASS, 5 FAIL, as above.
v0.3.0 qualified on Autobuild, run
20261226T194353Z-cd81262b4cb2-00b5540d, published
packages/oorexx_fortran_interpreter_v0.3.0; v0.4.0 likewise,
run 20261227T081023Z-f337e297576f-5d635df1.
No gfortran was available as an outside judge; that comparison
is owed and stated, not implied. Expected values in the v0.3
tests are from the Fortran standard's semantics as I know
them, which is exactly why the outside judge matters.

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
8. **Check the oracle.** v0.3 found a v0.1 test expecting the
   wrong E-format exponent. A passing test against a wrong
   expectation is a silently-wrong answer with a certificate.

Speed follows from these, not the other way round: the probe
is the plan, the refusal list is the roadmap, and each
increment turns one refusal into behaviour with a test that
failed before it.
