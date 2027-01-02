# oorexx_fortran_interpreter - sphere

Architecture: Tom Dyer. v0.1: Grok. v0.2-v0.14: Muse (Muse Spark 1.3).
Lane: rexxmas-fortran. Version 0.14.0, 2 January 2027.

Fortran 77/90 subset interpreted in ooRexx. Entry bin/fortran.rex;
engine FtEngine.cls (run(source) -> outcome/what/output/steps/vars),
FtDialect.cls (byte order, packing), FtSession.cls (journal stepping).
Check: bash check.sh (50 tests, self-contained, exact-output
regressions in tests/test_v03.rex to test_v14.rex, six
vendored FCVS programs in tests/fcvs/).
v0.4: COMPLEX/DOUBLE COMPLEX behave (FtComplex re/im values,
EQ/NE only, ordering refuses RELATIONAL_NOT_HERE).
v0.14: refusal frontier 2; FCVS 159/5/16;
v0.13: machine-code CALL surface (runUntilExternal/
resumeExternal, addressOf, storageImage/writeStorage);
v0.12: refusal frontier (alternate return, ASSIGN, direct
access, dummy procedures, sequence association, INQUIRE,
modelled files, COMMON/EQUIVALENCE layout); FCVS 148/3/29;
v0.11: ten FCVS FAILs fixed; FCVS 114 PASS/0 FAIL/66 REFUSE;
v0.10: ENTRY, BLOCK DATA, NAMELIST, Hollerith; FCVS 104/180;
v0.9: units as devices (OPEN FILE= registered device only),
host clock (deterministic), freeze/thaw/resumeRun;
v0.8: platform object (aix-power-be default, s370 IBM hex
float/EBCDIC) + COMMON/EQUIVALENCE storage by bytes;
FCVS 102 PASS/12 FAIL/66 REFUSE of 180 (judge/FCVS.md);
v0.7: NIST FCVS judge; v0.6: adapter to Rexxmas connector (libraries/connector/,
core vendored unmodified, ChatGPT's); v0.5: MODULE/USE/
CONTAINS and host-registered external
libraries (FtLibrary.cls, libraries/FtStatsLib.cls example);
unregistered USE refuses UNKNOWN_MODULE.
Refusals by name: TYPE_NOT_HERE,
ATTR_NOT_HERE, WHERE_NOT_HERE, ALLOCATE_NOT_HERE, OPEN_FILE_NOT_HERE,
DIV_ZERO, INTEGER_OVERFLOW, BOUNDS, UNDECLARED, UNDEFINED_VARIABLE,
UNDEFINED_LABEL, UNKNOWN_STATEMENT, UNKNOWN_SUBROUTINE,
UNKNOWN_FUNCTION, STEP_BUDGET, ENGINE_FAULT.
Owed: gfortran comparison; internal procedures;
allocatable arrays; derived types; NAMELIST; MATMUL family;
COMMON storage-unit aliasing (now entity position).
