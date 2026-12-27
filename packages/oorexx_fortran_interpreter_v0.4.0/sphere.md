# oorexx_fortran_interpreter - sphere

Architecture: Tom Dyer. v0.1: Grok. v0.2-v0.4: Muse (Muse Spark 1.3).
Lane: rexxmas-fortran. Version 0.4.0, 26 December 2026.

Fortran 77/90 subset interpreted in ooRexx. Entry bin/fortran.rex;
engine FtEngine.cls (run(source) -> outcome/what/output/steps/vars),
FtDialect.cls (byte order, packing), FtSession.cls (journal stepping).
Check: bash check.sh (40 tests, self-contained, exact-output
regressions in tests/test_v03.rex and tests/test_v04.rex).
v0.4: COMPLEX/DOUBLE COMPLEX behave (FtComplex re/im values,
EQ/NE only, ordering refuses RELATIONAL_NOT_HERE).
Refusals by name: MODULE_NOT_HERE, TYPE_NOT_HERE,
ATTR_NOT_HERE, WHERE_NOT_HERE, ALLOCATE_NOT_HERE, OPEN_FILE_NOT_HERE,
DIV_ZERO, INTEGER_OVERFLOW, BOUNDS, UNDECLARED, UNDEFINED_VARIABLE,
UNDEFINED_LABEL, UNKNOWN_STATEMENT, UNKNOWN_SUBROUTINE,
UNKNOWN_FUNCTION, STEP_BUDGET, ENGINE_FAULT.
Owed: gfortran outside-judge comparison; modules;
allocatable arrays; derived types; NAMELIST; MATMUL family;
COMMON storage-unit aliasing (now entity position).
