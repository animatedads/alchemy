/* test_sql_domain.rex -- which way a .NET program of a Windows machine takes to its SQL Server: in no domain, in a domain, and
 * out of it again (asked by lane clarify, REQ-00018251).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-31.
 * Used unchanged: oorexx_virtual_ad v0.1-dev45 (its door AdNetDoor and its client), oorexx_asm_machine_dotnet, mssqlshim.
 * PC1 10.0.10.51 and SQL1 10.0.10.60 with DC1 10.0.10.11, one switch. The program is tests/cage/files/dotnetsql/orders.exe.
 */
parse arg folder .                                  /* an empty folder for the databases */
nl = "0a"x
hq = aSwitch("HQ", 10); cables = .directory~new
lab = .AdLab~new("corp.example")
dc1 = lab~firstController("DC1", "0200.0000.0011", "10.0.10.11", 10, "Lab-Admin-1", "10.0.10.1", , "HQ")
call cable cables, "dc1", dc1, hq, 1
card = .VirtualWindowsServer~new("PC1", "0200.0000.0051", "", 10); card~setStatic("10.0.10.51", "255.255.255.0", "10.0.10.1", "10.0.10.11")
call cable cables, "pc1", card~port, hq, 2
scard = .VirtualWindowsServer~new("SQL1", "0200.0000.0060", "", 10); scard~setStatic("10.0.10.60", "255.255.255.0", "10.0.10.1", "10.0.10.11")
call cable cables, "sql1", scard~port, hq, 3
room = .MachineRoom~new
pc1 = room~windows(card, "Windows 11 with PowerShell 7.4."); sql1 = room~windows(scard, "Windows Server 2022 with PowerShell 7.4.")
front = .MsSqlFront~new(sql1, folder)
.SqlCmd~install(pc1); .CageDotNetTools~install(pc1)
f = .stream~new("tests/cage/files/dotnetsql/orders.exe"); f~open("read"); data = f~charIn(1, f~chars); f~close
ignore = pc1~world~file("C:\apps\orders.exe", data)
.WinProgramDoor~standard = .WatchedDoor            /* what AdDotNet.cls set, with a count of its runs */
t = .Tally~new
name = '"Server=10.0.10.60;User ID=sa;Database=shop"'; own = '"Server=10.0.10.60;Integrated Security=SSPI;Database=shop"'; trusted = '"Server=10.0.10.60;Trusted_Connection=yes;Database=shop"'
r = pc1~run("sqlcmd -S 10.0.10.60 -U sa -Q 'create database shop'"); t~is(1, r~err, "")
/* --- 1. in no domain */
r = pc1~run("C:\apps\orders.exe" name "make"); t~is(2, r~out || r~err, "made in shop" || nl)
r = pc1~run("C:\apps\orders.exe" name "add Ann 10.50"); t~is(3, r~out || r~err, "rows 1" || nl)
r = pc1~run("C:\apps\orders.exe" own "list"); t~has(4, r~out || r~err, "a login by the Windows account"); t~is(5, r~out, "")
r = pc1~run("C:\apps\orders.exe" trusted "list"); t~has(6, r~out || r~err, "a login by the Windows account"); t~is(7, r~out, "")
t~is(8, .WatchedDoor~runs, 0)
/* --- 2. joined: the way of the domain */
member = lab~member(card, "10.0.10.11", "10.0.10.1", , "HQ")
pc1~powershell~addModule(.AdCmdlets~new(member))
r = pc1~run("C:\apps\orders.exe" name "list"); t~has(9, r~out, "1 Ann 10.50"); t~is(10, .WatchedDoor~runs, 0)      /* it knows the domain and has not joined */
t~is(11, member~join("corp.example", "Administrator", "Lab-Admin-1")~code, "OK")
r = pc1~run("C:\apps\orders.exe" name "bad"); t~has(12, r~out, "SqlException 208 16 1 Invalid object name 'Nowhere'."); t~is(13, .WatchedDoor~runs, 1)
r = pc1~run("C:\apps\orders.exe" own "list"); t~has(17, r~out, "SqlException 18452"); t~is(18, .WatchedDoor~runs, 2)     /* Ganger is in no domain */
/* --- 3. out of the domain again: the first way */
member~machineKey = ""
r = pc1~run("C:\apps\orders.exe" name "list"); t~is(14, r~out || r~err, "1 Ann 10.50" || nl || "count 1" || nl); t~is(15, .WatchedDoor~runs, 2)
r = pc1~run("C:\apps\orders.exe" own "list"); t~has(16, r~out || r~err, "a login by the Windows account")
front~stop; lab~close
exit t~report("test_sql_domain")

::class WatchedDoor subclass AdNetDoor
::method runs class; expose n; if \var("N") then n = 0; return n
::method count class; expose n; if \var("N") then n = 0; n = n + 1
::method run
  use strict arg shell, full, node, words
  self~class~count
  return self~run:super(shell, full, node, words)

::routine aSwitch
  use strict arg name, vlan
  sw = .CiscoSwitch~new
  cmds = .array~of("enable", "configure terminal", "hostname" name, "vlan" vlan, "name SITE", "exit")
  do i = 1 to 4; cmds~appendAll(.array~of("interface GigabitEthernet0/" || i, "switchport access vlan" vlan, "no shutdown", "exit")); end
  cmds~append("end")
  sw~cli(cmds)
  return sw

::routine cable
  use strict arg cables, name, end1, sw, port
  c = .NetworkConnector~new(name)
  r = c~connect(end1, sw~port(port), .NetworkConnector~fibre)
  if r~left(1) = "%" then raise syntax 93.900 array(r)
  cables[name] = c
  return ""

::class Tally
::method init; expose n fails; n = 0; fails = 0
::method is
  expose n fails
  use strict arg id, got, want
  n = n + 1
  if got == want then return self
  fails = fails + 1; say "FAIL" id "got [" || got || "] want [" || want || "]"; return self
::method has
  expose n fails
  use strict arg id, text, part
  n = n + 1
  if text~pos(part) > 0 then return self
  fails = fails + 1; say "FAIL" id "[" || text || "] lacks [" || part || "]"; return self
::method report
  expose n fails
  use strict arg name
  if fails = 0 then do; say "PASS" name || ":" n "checks"; return 0; end
  say "FAIL" name || ":" fails "of" n; return 1

::requires "CageDotNetSql.cls"
::requires "AdDotNet.cls"
::requires "AdSqlNet.cls"
::requires "AdLab.cls"
::requires "AdCmdlets.cls"
::requires "CiscoSwitch.cls"
::requires "NetworkDevices.cls"
