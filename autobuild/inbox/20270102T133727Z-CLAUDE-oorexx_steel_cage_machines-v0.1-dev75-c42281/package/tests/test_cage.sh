#!/bin/sh
# test_cage.sh -- the machines of this package in a real Steel Cage.
# Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-28 and 2026-12-29.
# Needs ALCHEMY_REPO_ROOT. Uses packages/oorexx_steel_cage_v0.1-dev12 unchanged; this package's src goes first (CAGE_FIRST).
#   steps12  Tom's test, steps 1 and 2: a server from the cloud, used from a PC behind the router
#   mac      an Apple machine and an AIX machine beside the Linux and Windows machines
#   remote   PowerShell remoting and a session between two Windows machines, by name; the cable cut and mended
#   dotnet   programs of .NET on the Windows machines: run, copied through a session, run there; the same files on Linux
#   scripts  script files of PowerShell by path and through PATH, the execution policy of a desk and of a server, a script run remotely
#   mssql    a SQL Server lookalike on a Windows Server: sqlcmd from a PC, a Linux machine and the server itself, Invoke-Sqlcmd, the cable cut
#   names    the names on the drawing, from a Linux, an Apple, an AIX and a Windows machine (needs the cage's own cards, v0.1-dev5)
#   scp      files between Linux, Apple and AIX machines, by the names on the drawing; refusals; the cable cut and mended
#   units    unit files that a person writes, systemctl, journalctl, a power failure, a killed server
#   walls    ufw and the cmdlets of NetFirewall, seen from the other machines
#   tables   iptables, and what it does to the machine itself
#   everyday Test-Connection, reboot, tree, history, digests
#   windows  Get-NetTCPConnection, DNS, Env:, where.exe, Restart-Computer, what is not modelled
#   accounts Get-LocalUser, Add-LocalGroupMember, net user, net localgroup; Invoke-RestMethod with JSON from a web server
#   web      python3 -m http.server and nginx on a Linux machine; curl, wget, an access list, the cable, the power
#   console2001  the administration server of an AS/400 of the cage, asked with curl
#   sqlnet   a compiled .NET program on a PC and its SQL Server lookalike behind the router (needs dotnet v0.1-dev19)
#   session  a script of PowerShell with its own SqlConnection, compared with real PowerShell 7.4.6
#   target   the three steps together: a server from the cloud, Ringer (mysql), Ganger (sqlcmd) and AlchemyOS4 (isql)
# For each: the lines typed are tests/cage/NAME.lines; what the cage must show is tests/cage/NAME.expected.
HERE=$(cd "$(dirname "$0")/.." && pwd)
CAGE_HOME="$ALCHEMY_REPO_ROOT/packages/oorexx_steel_cage_v0.1-dev12"; export CAGE_HOME
[ -d "$CAGE_HOME" ] || { echo "FAIL test_cage: no $CAGE_HOME"; exit 1; }
CAGE_FIRST="$HERE/src"; export CAGE_FIRST
. "$CAGE_HOME/bin/env.sh" || exit 1
bad=0
# dotnet: programs that the C# compiler wrote, run by the .NET chip of oorexx_asm_machine_dotnet (lane rexxmas-dotnet) on the
# Windows machines of a cage. The programs are in that package (tests/assemblies); they are copied to a folder as .exe files.
NET="$ALCHEMY_REPO_ROOT/packages/oorexx_asm_machine_dotnet_v0.1-dev36"; ASM="$ALCHEMY_REPO_ROOT/packages/oorexx_asm_machine_v0.1-dev76"
[ -d "$NET/tests/assemblies" ] && [ -d "$ASM/src" ] || { echo "FAIL test_cage: no $NET or no $ASM"; exit 1; }
DOTNET_PROGRAMS=$(mktemp -d); export DOTNET_PROGRAMS
for f in csharp1 csharp2 csharp3 csharp4; do cp "$NET/tests/assemblies/$f.dll" "$DOTNET_PROGRAMS/$f.exe" || exit 1; done
cp "$HERE/tests/cage/files/dotnet/run.bat" "$DOTNET_PROGRAMS/run.bat" || exit 1
REXX_PATH="$REXX_PATH:$HERE/tests/cage:$NET/src:$ASM/src"; export REXX_PATH
CAGE_FILES="$HERE/tests/cage/files"; export CAGE_FILES
# mssql: a SQL Server lookalike on a Windows Server of the cage: mssqlshim (lane mssql-front) with NoSQLServer, unchanged
K="$ALCHEMY_REPO_ROOT/packages"; MS="$K/mssqlshim_v0.1-dev32"
[ -d "$MS/src" ] || { echo "FAIL test_cage: no $MS"; exit 1; }
# Ganger wants its own NoSQLServer (v0.94-dev20). The cage's path has an older one for the other transcripts, so for the
# transcript mssql Ganger's folders stand FIRST. (v0.1-dev33 put them last: the older NoSQLServer was found, the server
# answered "Fault inside this server", and that answer was saved as the expected one. v0.1-dev34 mends it.)
MSPATH="$MS/src:$K/nosqlserver_v0.94-dev20/src:$K/alchemy_objects_v0.8/src:$K/oorexx_crypto_v0.8.6/src:$K/runtime_reference_v0.4/src:$K/oorexx_foreign_runtime_v0.22.6/rexx"
CAGEPATH="$REXX_PATH"
LD_LIBRARY_PATH="$K/oorexx_foreign_runtime_v0.22.6/build:$K/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"; export LD_LIBRARY_PATH
for name in steps12 mac names scp web accounts units walls tables clock winclock everyday windows console2001 remote dotnet scripts mssql; do
  T=$(mktemp -d); chmod 777 "$T"
  REXX_PATH="$CAGEPATH"; [ "$name" = mssql ] && REXX_PATH="$MSPATH:$CAGEPATH"; export REXX_PATH
  CONSOLE="$CAGE_HOME/bin/console.rex"; case "$name" in *clock) CONSOLE="$HERE/tests/cage/clockrun.rex";; esac          # a console that knows "wait 10 minutes"
  rexx "$CONSOLE" "$HERE/tests/cage/$name.cage" "$T" < "$HERE/tests/cage/$name.lines" > "$T/got.txt" 2>&1
  if grep -q "Fault inside this server\|unexpected condition\|Error [0-9][0-9]* running" "$HERE/tests/cage/$name.expected"; then
    echo "FAIL test_cage $name: the expected answers hold a fault of a server or of ooRexx; they were saved without being read"; bad=1
  elif cmp -s "$T/got.txt" "$HERE/tests/cage/$name.expected"; then
    echo "PASS test_cage $name: $(grep -c . "$HERE/tests/cage/$name.lines") lines typed in a Steel Cage, the answers as expected"
  else
    echo "FAIL test_cage $name: the cage showed something else"; diff "$HERE/tests/cage/$name.expected" "$T/got.txt" | head -40; bad=1
  fi
  rm -rf "$T"
done
T=$(mktemp -d); chmod 777 "$T"
REXX_PATH="$MSPATH:$CAGEPATH" ESTATE_PACKAGES="$K" rexx "$HERE/tests/cage/digest.rex" "$HERE/tests/cage/mssql.cage" "$T" || bad=1
rm -rf "$T"
# target: Tom Dyer's three steps in one room. Ringer (msqlshim), Ganger (mssqlshim) and AlchemyOS4 (oorexx_as400_platform),
# each unchanged, in one process: Ganger's NoSQLServer (v0.94-dev20) stands first and serves all three.
TPATH="$MSPATH:$CAGEPATH:$K/oorexx_as400_platform_v0.1-dev63/src"
for d in oorexx_crypto_v0.1/src oorexx_asm_machine_dotnet_v0.1-dev36/src oorexx_asm_machine_v0.1-dev76/src oorexx_pl1_interpreter_v0.34/src oorexx_screen_designer_v0.1-dev10/plugins/screens oorexx_oodialog_designer_v0.84/src oorexx_terminal_machine_v0.22-candidate27/src oorexx_queue_fabric_v0.9-dev15/src oorexx_text_extender_v0.1-dev1/src oorexx_storage_fabric_v0.1-dev24-zoning2/src oorexx_ldap_identity_v0.1-dev9 oorexx_cisco_switch_v3.6.2/src oorexx_cloud_emulator_v1.2.0/src oorexx_snmp_v0.1-dev2/src oorexx_event_runtime_v0.1-dev1/src oorexx_snmp_wire_v0.1-dev1/src oorexx_imap_v0.1-dev23/src oorexx_smtp_secure_stack_v0.1-dev9.2 oorexx_crypto_auth/src msqlshim_v0.22-dev3 msqlshim_v0.22-dev3/src; do
  [ -d "$K/$d" ] || { echo "FAIL test_cage target: no $K/$d"; exit 1; }
  TPATH="$TPATH:$K/$d"
done
CAGE_SHOP="$K/oorexx_as400_platform_v0.1-dev63/examples/SHOP"; export CAGE_SHOP
T=$(mktemp -d); chmod 777 "$T"
REXX_PATH="$TPATH" ESTATE_PACKAGES="$K" rexx "$CAGE_HOME/bin/console.rex" "$HERE/tests/cage/target.cage" "$T" < "$HERE/tests/cage/target.lines" > "$T/got.txt" 2>&1
if grep -q "Fault inside this server\|unexpected condition\|Error [0-9][0-9]* running" "$HERE/tests/cage/target.expected"; then
  echo "FAIL test_cage target: the expected answers hold a fault of a server or of ooRexx; they were saved without being read"; bad=1
elif cmp -s "$T/got.txt" "$HERE/tests/cage/target.expected"; then
  echo "PASS test_cage target: $(grep -c . "$HERE/tests/cage/target.lines") lines typed in a Steel Cage, the answers as expected"
else
  echo "FAIL test_cage target: the cage showed something else"; diff "$HERE/tests/cage/target.expected" "$T/got.txt" | head -40; bad=1
fi
rm -rf "$T"
# sqlnet: a compiled .NET program (files/dotnetsql/orders.cs) on a PC, its SqlConnection over the switch and the router to Ganger.
# The classes are those of oorexx_asm_machine_dotnet v0.1-dev32; Ganger is mssqlshim v0.1-dev20.
NET="$K/oorexx_asm_machine_dotnet_v0.1-dev36"; ASM="$K/oorexx_asm_machine_v0.1-dev76"; MS="$K/mssqlshim_v0.1-dev32"
[ -d "$NET/src" ] && [ -d "$ASM/src" ] && [ -d "$MS/src" ] || { echo "FAIL test_cage sqlnet: no $NET, $ASM or $MS"; exit 1; }
T=$(mktemp -d); chmod 777 "$T"
REXX_PATH="$HERE/src:$MS/src:$K/nosqlserver_v0.94-dev20/src:$K/alchemy_objects_v0.8/src:$K/oorexx_crypto_v0.8.6/src:$K/runtime_reference_v0.4/src:$K/oorexx_foreign_runtime_v0.22.6/rexx:$NET/src:$ASM/src:$CAGEPATH" rexx "$CAGE_HOME/bin/console.rex" "$HERE/tests/cage/sqlnet.cage" "$T" < "$HERE/tests/cage/sqlnet.lines" > "$T/got.txt" 2>&1
if cmp -s "$T/got.txt" "$HERE/tests/cage/sqlnet.expected"; then
  echo "PASS test_cage sqlnet: $(grep -c . "$HERE/tests/cage/sqlnet.lines") lines typed in a Steel Cage, the answers as expected"
else
  echo "FAIL test_cage sqlnet: the cage showed something else"; diff "$HERE/tests/cage/sqlnet.expected" "$T/got.txt" | head -40; bad=1
fi
rm -rf "$T"
# session: a script of PowerShell that makes System.Data.SqlClient objects itself (files/dotnetsql/session.ps1). session.real is what
# real PowerShell 7.4.6 with Microsoft's SqlClient printed for it against the same Ganger over TCP (2027-01-01, TZ=UTC).
T=$(mktemp -d); chmod 777 "$T"
REXX_PATH="$HERE/src:$MS/src:$K/nosqlserver_v0.94-dev20/src:$K/alchemy_objects_v0.8/src:$K/oorexx_crypto_v0.8.6/src:$K/runtime_reference_v0.4/src:$K/oorexx_foreign_runtime_v0.22.6/rexx:$NET/src:$ASM/src:$CAGEPATH" rexx "$CAGE_HOME/bin/console.rex" "$HERE/tests/cage/sqlnet.cage" "$T" < "$HERE/tests/cage/session.lines" > "$T/got.txt" 2>&1
sed 's/^cage> //; 1,3d' "$T/got.txt" > "$T/session.txt"
if cmp -s "$T/session.txt" "$HERE/tests/cage/session.real"; then
  echo "PASS test_cage session: $(wc -l < "$HERE/tests/cage/session.real") lines of a script with SqlClient objects, as real PowerShell prints them"
else
  echo "FAIL test_cage session: not what real PowerShell prints"; diff "$HERE/tests/cage/session.real" "$T/session.txt" | head -40; bad=1
fi
rm -rf "$T"
# test_sql_domain.rex: the same program on a machine that joins a domain of oorexx_virtual_ad v0.1-dev45 and leaves it again
AD="$K/oorexx_virtual_ad_v0.1-dev52"; [ -d "$AD/src" ] || { echo "FAIL test_cage: no $AD"; exit 1; }
ADPATH="$HERE/src:$MS/src:$AD/src"
for d in nosqlserver_v0.94-dev20/src oorexx_cloud_emulator_v1.5.1/src oorexx_ldap_identity oorexx_secret_broker_v0.2/src oorexx_dns_server_v0.1-dev10/src oorexx_crypto_v0.8.6/src runtime_reference_v0.4/src oorexx_cisco_switch_v3.6.2/src oorexx_ringer_cage_v0.1-dev1/src msqlshim_v0.22-dev3 msqlshim_v0.22-dev3/src nosqlserver_v0.94-dev13/src alchemy_objects_v0.8/src oorexx_foreign_runtime_v0.22.6/rexx; do
  [ -d "$K/$d" ] || { echo "FAIL test_cage: no $K/$d"; exit 1; }
  ADPATH="$ADPATH:$K/$d"
done
T=$(mktemp -d); chmod 777 "$T"
( cd "$HERE" && REXX_PATH="$ADPATH:$ASM/src:$NET/src:$CAGEPATH" rexx tests/test_sql_domain.rex "$T" ) || bad=1
rm -rf "$T"
rm -rf "$DOTNET_PROGRAMS"
exit $bad
