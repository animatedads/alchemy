#!/bin/sh
# run_tests.sh [witness-file [dotnet-root]] - Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
# The .NET flavour stands beside oorexx_asm_machine and needs its src: the newest oorexx_asm_machine_v* beside this package,
# or the folder that ASM_MACHINE_SRC names.  STEEL_CAGE_MACHINES names a package folder for the door test.
# In Autobuild the package stands alone: integration.json sets both (dev15).
# witness-file: opcode.def of the .NET runtime (github.com/dotnet/runtime, src/coreclr/inc/opcode.def).  It is not shipped.
# dotnet-root: a folder with dotnet, ilasm and the shared framework of .NET (README.md says how to make one from NuGet).
# Without them the comparisons with the witnesses are skipped and say so.  CIL_WITNESS_OPCODES and CIL_WITNESS_DOTNET name them too.
cd "$(dirname "$0")" || exit 2
if [ -z "$ASM_MACHINE_SRC" ]; then
  A=$(ls -d ../oorexx_asm_machine_v* 2>/dev/null | sort -V | tail -1)
  [ -n "$A" ] && ASM_MACHINE_SRC="$A/src"
fi
[ -f "$ASM_MACHINE_SRC/AsmMachineCore.cls" ] || { echo "FAILED: oorexx_asm_machine is not beside this package; set ASM_MACHINE_SRC to its src"; exit 2; }
echo "0 oorexx_asm_machine from $ASM_MACHINE_SRC"
REXX_PATH="$PWD/src:$ASM_MACHINE_SRC:$REXX_PATH"; export REXX_PATH
W1="${1:-$CIL_WITNESS_OPCODES}"; W2="${2:-$CIL_WITNESS_DOTNET}"
bad=0
# the estate bans "+0" behind a value: it reads as a cast and is none.
# (until 0.1-dev8 this line had the ] of the set in the wrong place and found nothing. Put right in 0.1-dev9; the files have none.)
if grep -n '[]A-Za-z0-9_)]+0\([^.0-9A-Za-z_]\|$\)' src/*.cls cil.rex; then echo "FAILED: +0 behind a value in the lines above"; bad=1; fi
# CATCH and FINALLY are not in most installed ooRexx: the classes do without them.
if grep -niE "^\s*(catch|finally)\b" src/*.cls cil.rex; then echo "FAILED: CATCH or FINALLY in the lines above"; bad=1; fi
echo "1 the suite"; rexx tests/test_cil.rex || bad=1
echo "1b compiled assemblies"; rexx tests/test_image.rex || bad=1
echo "1g generic classes and methods of the program"; rexx tests/test_generics.rex || bad=1
echo "1l LINQ and the other classes of guest.dll"; rexx tests/test_linq.rex || bad=1
echo "1n formats, cultures, Convert, StringBuilder, Lazy, Random, initializers that fail"; rexx tests/test_base.rex || bad=1
echo "1o 12000 numbers in random formats"; rexx tests/test_formats.rex || bad=1
echo "1p 16000 random dates and time spans, written and read"; rexx tests/test_dates.rex || bad=1
echo "1t threads, time, tasks, locks and concurrent collections"; rexx tests/test_threads.rex || bad=1
echo "1u Span, Memory, stackalloc, Index, Range"; rexx tests/test_spans.rex || bad=1
echo "1v ordinary programs for .NET 10, Path, readers and writers"; rexx tests/test_system.rex || bad=1
echo "1w immutable and frozen collections, channels, Uri, hash codes, the texts of exceptions"; rexx tests/test_library.rex || bad=1
echo "1x BigInteger, Int128, UInt128"; rexx tests/test_big.rex || bad=1
echo "1m the functions of Math: against mpmath, against the special cases of the .NET runtimes, and with more digits forced"
rexx tests/test_math.rex tests/math.txt 8 || bad=1
rexx tests/test_math.rex tests/math_laid.net8 8 || bad=1
rexx tests/test_math.rex tests/math_laid.net8 9 || bad=1
rexx tests/test_math.rex tests/math_laid.net10 10 || bad=1
rexx tests/test_math.rex tests/math_laid.net10 11 || bad=1
rexx tests/test_math.rex tests/math.txt 8 38 | grep -q " 3000 pass, 0 fail; [1-9][0-9]* time" || { echo "FAILED: math.txt with more digits forced"; bad=1; }
S=$(ls -d ../oorexx_steel_cage_machines_v* 2>/dev/null | sort -V | tail -1)
[ -n "$STEEL_CAGE_MACHINES" ] && S="$STEEL_CAGE_MACHINES"      # Autobuild (dev15): integration.json names the version
if [ -f "$S/src/PsShell.cls" ] && grep -q "class WinProgramDoor" "$S/src/PsShell.cls"; then
  echo "1c plugged into a Windows machine of $S"; REXX_PATH="$REXX_PATH:$S/src" rexx tests/test_door.rex || bad=1
else echo "1c SKIPPED: no oorexx_steel_cage_machines with a program door (0.1-dev25 or later) is beside this package"; fi
# SqlClient (dev16): mssqlshim and what it needs.  Each name is a package folder; integration.json sets them in Autobuild.
SQL=""
for v in MSSQLSHIM_PACKAGE:mssqlshim NOSQLSERVER_PACKAGE:nosqlserver ALCHEMY_OBJECTS_PACKAGE:alchemy_objects OOREXX_CRYPTO_PACKAGE:oorexx_crypto RUNTIME_REFERENCE_PACKAGE:runtime_reference; do
  eval "D=\$${v%:*}"
  [ -n "$D" ] || D=$(ls -d ../${v#*:}_v* 2>/dev/null | sort -V | tail -1)
  [ -d "$D/src" ] && SQL="$SQL:$D/src"
done
if [ "$(echo "$SQL" | tr ':' '\n' | grep -c .)" = 5 ]; then
  echo "1s SqlClient against mssqlshim"; REXX_PATH="$REXX_PATH$SQL" rexx tests/test_sql.rex || bad=1
  echo "1h the SqlClient classes for a host without a program"; REXX_PATH="$REXX_PATH$SQL" rexx tests/test_session.rex || bad=1
else echo "1s SKIPPED: mssqlshim, nosqlserver, alchemy_objects, oorexx_crypto and runtime_reference are not all named or beside this package"; fi
echo "2 the published set against the table of the .NET runtime"; rexx tests/witness/opcodes.rex "$W1" || bad=1
echo "3 the examples from the command line"
[ "$(rexx cil.rex run examples/hello.il)" = "Hello from CIL" ] || { echo "FAILED: hello.il"; bad=1; }
[ "$(rexx cil.rex run examples/factorial.il | tail -1)" = "20922789888000" ] || { echo "FAILED: factorial.il"; bad=1; }
[ "$(rexx cil.rex run examples/shapes.il | head -2 | tail -1)" = "shape of 10" ] || { echo "FAILED: shapes.il"; bad=1; }
[ "$(rexx cil.rex run examples/safe.il | tail -1)" = "nothing to do" ] || { echo "FAILED: safe.il"; bad=1; }
rexx cil.rex run examples/points.il | cmp -s - tests/points.expected; [ $? = 0 ] || { echo "FAILED: points.il"; bad=1; }
rexx cil.rex run examples/circle.il | cmp -s - tests/circle.expected; [ $? = 0 ] || { echo "FAILED: circle.il"; bad=1; }
rexx cil.rex run tests/assemblies/csharp6.dll | cmp -s - tests/assemblies/csharp6.expected; [ $? = 0 ] || { echo "FAILED: csharp6.dll from the command line"; bad=1; }
[ "$(rexx cil.rex run examples/primes.il)" = "2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 " ] || { echo "FAILED: primes.il"; bad=1; }
rexx cil.rex run examples/guess.il --input '50\n75\n62\n' | grep -q "3 guesses" || { echo "FAILED: guess.il"; bad=1; }
rexx cil.rex run tests/assemblies/csharp17.dll --runtime 11 | cmp -s - tests/assemblies/csharp17.expected; [ $? = 0 ] || { echo "FAILED: csharp17.dll from the command line"; bad=1; }
rexx cil.rex run tests/assemblies/csharp2.dll --input 'tom\n' | cmp -s - tests/assemblies/csharp2.expected; [ $? = 0 ] || { echo "FAILED: csharp2.dll from the command line"; bad=1; }
rexx cil.rex run tests/assemblies/csharp2.dll --input 'tom\n' > /dev/null; [ $? = 3 ] || { echo "FAILED: the exit code of csharp2.dll"; bad=1; }
[ "$(rexx cil.rex run tests/assemblies/csharp3.dll -- a bb ccc | head -1)" = "arguments: 3" ] || { echo "FAILED: the arguments of csharp3.dll"; bad=1; }
echo "4 the chip and the assembler against ilasm and the .NET runtime"
if [ -n "$W2" ] && [ -n "$CIL_WITNESS_CSC" ]; then      # guest.dll is what the compiler makes of guest/*.cs (dev24)
  G=$(mktemp -d)/guest.dll; CIL_WITNESS_DOTNET_ROOT="$W2" sh guest/build.sh "$G"; cmp "$G" guest/guest.dll && echo "guest.dll is what its six sources give" || { echo "FAILED: guest.dll is not what its sources give"; bad=1; }; rm -rf "$(dirname "$G")"
fi
if [ -n "$W2" ]; then T=$(mktemp -d); rexx tests/witness/real_dotnet.rex "$W2" "$T" 300 1 || bad=1; rm -rf "$T"
else echo "SKIPPED: give the folder of dotnet and ilasm"; fi
[ $bad = 0 ] && echo "ALL PASSED" || echo "SOMETHING FAILED"
exit $bad
