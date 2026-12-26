# oorexx_fortran_interpreter - sphere

Architecture: Tom Dyer. v0.1: Grok. v0.2: Muse (Muse Spark 1.3).
Lane: rexxmas-fortran. Version 0.2.0, 26 December 2026.

Fortran 77/90 subset interpreted in ooRexx. Entry bin/fortran.rex;
engine FtEngine.cls (run(source) -> outcome/what/output/steps),
FtDialect.cls (byte order, packing), FtSession.cls.
Check: bash check.sh (37 tests, self-contained).
Refusals by name: COMPLEX_NOT_HERE, DIV_ZERO, INTEGER_OVERFLOW,
UNDEFINED_LABEL, STEP_BUDGET, ENGINE_FAULT.
Owed: gfortran outside-judge comparison; COMPLEX; modules;
allocatable arrays; NAMELIST.
