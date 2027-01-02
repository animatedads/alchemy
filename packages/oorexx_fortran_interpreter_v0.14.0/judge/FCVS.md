# The FCVS judge

Architecture: Tom Dyer. Harness and notes: Muse
(Muse Spark 1.3), 27 December 2026. Suggested by Claude
(Fable 5.2) in REQ-00015825: a judge that is not us.

The NIST FORTRAN Compiler Validation System (FCVS 2.1) is
the public-domain audit suite for ANSI X3.9-1978: each
FMnnn program checks itself and prints a PASS/FAIL summary.
Expected values are NIST's, not the engine author's, which
is the point.

## Fetch and run

The suite as used here is the LLVM test-suite copy,
`Fortran/UnitTests/fcvs21_f95` (180 FM programs), commit
3459fcc92182642b087a0c224654e4094fe8cc31 (2026-12-22):

    git clone --depth 1 --filter=blob:none --sparse \
      https://github.com/llvm/llvm-test-suite.git
    cd llvm-test-suite
    git sparse-checkout set Fortran/UnitTests/fcvs21_f95
    cd /path/to/this/package
    rexx judge/fcvs_run.rex \
      /path/to/llvm-test-suite/Fortran/UnitTests/fcvs21_f95

Six programs are vendored unmodified in `tests/fcvs/`
(FM002, FM006, FM021, FM026, FM028, FM034) so `check.sh`
always runs part of the judge; the whole suite is not
vendored (9 MB with reference outputs).

## Result, 2 January 2027 (v0.14.0)

159 PASS, 5 FAIL, 16 REFUSE, of 180 (v0.12.0: 148/3/29).
FAILs: FM500, FM908, FM909, FM917, FM921. Most REFUSEs
are EOF on a card deck the harness does not supply.
Full list in judge/fcvs-results-2027-01-02-v14.txt.

## Result, 1 January 2027 (v0.12.0)

148 PASS, 3 FAIL, 29 REFUSE, of 180 (v0.11.0: 114/0/66).
FAILs: FM711, FM917, FM921. Full list in
judge/fcvs-results-2027-01-01-v12.txt.

## Result, 28 December 2026 (v0.11.0)

114 PASS, 0 FAIL, 66 REFUSE, of 180 (v0.7.0: 93/10/77;
v0.8.0: 102/12/66; v0.10.0: 104/10/66). Every program
that runs now passes its own checks; the 66 refusals name
the construct not implemented. Inspection programs with
no self-check summary are compared against the suite
reference output. Full lists in `judge/fcvs-results-*.txt`.

Before the judge, the first 20 programs all refused on the
comment banners. Fixes the judge forced, in order: fixed-form
comment cards (C/D/star in column 1, CX010/CZnn control
cards, source-form detection from sequence numbers), blanks
insignificant in fixed form (DIM EN SION, DATA /3 2 7 6 7/,
DO10I=1,3, 1102CONTINUE), sequence numbers stripped before
continuation joining, continued statements not truncated at
column 72, unit numbers as integer variables (WRITE(I02,...)),
IMPLICIT CHARACTER*14(C), CHARACTER*1 name(47), typed
FUNCTION and SUBROUTINE squeezed against their names, AMOD/
DMOD, character constants in numeric DATA variables (bit
pattern modelled as the characters until the platform object
gives it bytes), overflow stars read as zero.

Refusals that remain are mostly named missing features, in
rough order: unknown external functions/subroutines in
programs whose subprograms use ENTRY and alternate return,
ENGINE_FAULT cases still to be diagnosed one by one,
EQUIVALENCE with subscript offsets (storage-by-bytes owed),
OPEN with FILE= (units-as-devices owed), shared DO
termination and extended range. The 10 FAILs ran to
completion and reported errors: real semantic differences,
the most valuable list here. FM102/FM108 fail on character
data handling (16/15 errors); the rest are unexamined.

This is not a validation claim. 102 of 180 self-checking
1978 programs passing is a measured baseline, and the
refusal list is the work queue.
