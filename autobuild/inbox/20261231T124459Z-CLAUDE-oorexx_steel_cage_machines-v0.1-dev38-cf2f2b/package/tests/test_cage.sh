#!/bin/sh
# test_cage.sh -- the machines of this package in a real Steel Cage.
# Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-28 and 2026-12-29.
# Needs ALCHEMY_REPO_ROOT. Uses packages/oorexx_steel_cage_v0.1-dev7 unchanged; this package's src goes first (CAGE_FIRST).
#   steps12  Tom's test, steps 1 and 2: a server from the cloud, used from a PC behind the router
#   mac      an Apple machine and an AIX machine beside the Linux and Windows machines
#   remote   PowerShell remoting and a session between two Windows machines, by name; the cable cut and mended
#   dotnet   programs of .NET on the Windows machines: run, copied through a session, run there; the same files on Linux
#   scripts  script files of PowerShell by path and through PATH, the execution policy of a desk and of a server, a script run remotely
#   mssql    a SQL Server lookalike on a Windows Server: sqlcmd from a PC, a Linux machine and the server itself, Invoke-Sqlcmd, the cable cut
#   names    the names on the drawing, from a Linux, an Apple, an AIX and a Windows machine (needs the cage's own cards, v0.1-dev5)
# For each: the lines typed are tests/cage/NAME.lines; what the cage must show is tests/cage/NAME.expected.
HERE=$(cd "$(dirname "$0")/.." && pwd)
CAGE_HOME="$ALCHEMY_REPO_ROOT/packages/oorexx_steel_cage_v0.1-dev7"; export CAGE_HOME
[ -d "$CAGE_HOME" ] || { echo "FAIL test_cage: no $CAGE_HOME"; exit 1; }
CAGE_FIRST="$HERE/src"; export CAGE_FIRST
. "$CAGE_HOME/bin/env.sh" || exit 1
bad=0
# dotnet: programs that the C# compiler wrote, run by the .NET chip of oorexx_asm_machine_dotnet (lane rexxmas-dotnet) on the
# Windows machines of a cage. The programs are in that package (tests/assemblies); they are copied to a folder as .exe files.
NET="$ALCHEMY_REPO_ROOT/packages/oorexx_asm_machine_dotnet_v0.1-dev12"; ASM="$ALCHEMY_REPO_ROOT/packages/oorexx_asm_machine_v0.1-dev75"
[ -d "$NET/tests/assemblies" ] && [ -d "$ASM/src" ] || { echo "FAIL test_cage: no $NET or no $ASM"; exit 1; }
DOTNET_PROGRAMS=$(mktemp -d); export DOTNET_PROGRAMS
for f in csharp1 csharp2 csharp3 csharp4; do cp "$NET/tests/assemblies/$f.dll" "$DOTNET_PROGRAMS/$f.exe" || exit 1; done
cp "$HERE/tests/cage/files/dotnet/run.bat" "$DOTNET_PROGRAMS/run.bat" || exit 1
REXX_PATH="$REXX_PATH:$HERE/tests/cage:$NET/src:$ASM/src"; export REXX_PATH
CAGE_FILES="$HERE/tests/cage/files"; export CAGE_FILES
# mssql: a SQL Server lookalike on a Windows Server of the cage: mssqlshim (lane mssql-front) with NoSQLServer, unchanged
K="$ALCHEMY_REPO_ROOT/packages"; MS="$K/mssqlshim_v0.1-dev8"
[ -d "$MS/src" ] || { echo "FAIL test_cage: no $MS"; exit 1; }
# Ganger wants its own NoSQLServer (v0.94-dev19). The cage's path has an older one for the other transcripts, so for the
# transcript mssql Ganger's folders stand FIRST. (v0.1-dev33 put them last: the older NoSQLServer was found, the server
# answered "Fault inside this server", and that answer was saved as the expected one. v0.1-dev34 mends it.)
MSPATH="$MS/src:$K/nosqlserver_v0.94-dev19/src:$K/alchemy_objects_v0.8/src:$K/oorexx_crypto_v0.8.6/src:$K/runtime_reference_v0.4/src:$K/oorexx_foreign_runtime_v0.22.6/rexx"
CAGEPATH="$REXX_PATH"
LD_LIBRARY_PATH="$K/oorexx_foreign_runtime_v0.22.6/build:$K/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"; export LD_LIBRARY_PATH
for name in steps12 mac names remote dotnet scripts mssql; do
  T=$(mktemp -d); chmod 777 "$T"
  REXX_PATH="$CAGEPATH"; [ "$name" = mssql ] && REXX_PATH="$MSPATH:$CAGEPATH"; export REXX_PATH
  rexx "$CAGE_HOME/bin/console.rex" "$HERE/tests/cage/$name.cage" "$T" < "$HERE/tests/cage/$name.lines" > "$T/got.txt" 2>&1
  if grep -q "Fault inside this server\|unexpected condition\|Error [0-9][0-9]* running" "$HERE/tests/cage/$name.expected"; then
    echo "FAIL test_cage $name: the expected answers hold a fault of a server or of ooRexx; they were saved without being read"; bad=1
  elif cmp -s "$T/got.txt" "$HERE/tests/cage/$name.expected"; then
    echo "PASS test_cage $name: $(grep -c . "$HERE/tests/cage/$name.lines") lines typed in a Steel Cage, the answers as expected"
  else
    echo "FAIL test_cage $name: the cage showed something else"; diff "$HERE/tests/cage/$name.expected" "$T/got.txt" | head -40; bad=1
  fi
  rm -rf "$T"
done
rm -rf "$DOTNET_PROGRAMS"
exit $bad
