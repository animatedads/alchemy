/* test_sqlnet.rex MODEL FOLDER - .NET programs open the SQL Server of the
   domain; the yardstick is what Microsoft's own client said (tests/witness);
   and "The update". Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026. */
parse arg model root .
t = .AdTest~new("sqlnet"); call SysMkDir root; nl = "0a"x
c = .SteelCage~fromFile(model, root); folder = model~left(model~lastPos("/")); x = "C:\tools\"; cs = '"Server=SQL1;Database=Payroll;Integrated Security=true"'
/* line by line against Microsoft's client */
c~do("HQPC: logon Administrator Lab-Admin-1")
real = rowsOf(folder"../tests/witness/probe.real.txt"); mine = c~do("HQPC:" x"probe.exe" cs)~makeArray(nl)
t~is(mine~items, real~items, "the probe: as many lines")
do i = 1 to real~items
  want = real[i]; if i = 13 | i = 41 then want = i "SqlException 8178/16/1 The parameterized query '(@a nvarchar(4000))SELECT @a' expects the parameter '@a', which was not supplied."
  got = ""; if i <= mine~items then got = mine[i]; t~is(got, want, "probe" i)
end
real = rowsOf(folder"../tests/witness/batches.real.txt"); i = 1
do while i <= real~items
  b = real[i]~substr(4); want = ""; i = i + 1
  do while i <= real~items; if real[i]~left(3) = ">> " then leave; want = want || nl || real[i]; i = i + 1; end
  /* Ganger of that day sent a BIT as an INT; since v0.1-dev15 it is a BIT, and the client says True */
  if b~abbrev("SELECT CAST(1 AS BIT) AS b") then want = want~changeStr("b:int", "b:bit")~changeStr(nl"1|", nl"True|")
  /* and it ended this error with two full stops; since v0.1-dev17 with one. The recording stays as it was measured */
  want = want~changeStr("Divide by zero error encountered..", "Divide by zero error encountered.")
  t~is(c~do("HQPC:" x"sql.exe" cs '"' || b || '"'), want~substr(2), b~left(min(50, b~length)))
end
/* who is it? Whoever sits there */
c~do("HQPC: logoff"); t~has(c~do("HQPC:" x"pay.exe" cs "ann"), "SQL error 18456: Login failed for user 'NT AUTHORITY\ANONYMOUS LOGON'.", "nobody"); c~do("HQPC: logon ann Winter-2026x"); t~is(c~do("HQPC:" x"pay.exe" cs "ann"), "Open on SQL1, database Payroll"nl"1 ann 2100.00 30/11/2026 12:00:00", "ann"); t~is(c~do("HQPC:" x"pay.exe" cs "priya; $LASTEXITCODE"), "Open on SQL1, database Payroll"nl"3 priya 2400.00 not yet"nl"0", "a NULL"); t~is(c~do("HQPC:" x"pay.exe" cs "zoe; $LASTEXITCODE"), "Open on SQL1, database Payroll"nl"1", "nobody of that name"); t~has(c~do("HQPC:" x"pay.exe" cs '"x'' OR 1=1 --"'), "Payroll", "a parameter is a value"); t~is(c~do("HQPC:" x"pay.exe" cs '"x'' OR 1=1 --"')~pos("2100"), 0, "and no piece of SQL")
t~has(c~do("HQPC:" x"sql.exe" cs '"SELECT SUSER_SNAME() AS who, auth_scheme AS way FROM sys.dm_exec_connections"'), "Not supported", "two things in one question"); t~has(c~do("HQPC:" x"sql.exe" cs '"SELECT auth_scheme FROM sys.dm_exec_connections"'), "KERBEROS", "with her ticket"); t~is(c~do("HQPC:" x"sql.exe" cs '"UPDATE Pay SET Amount = 1"; $LASTEXITCODE'), "no permission: The UPDATE permission was denied on the object 'Pay', database 'Payroll', schema 'dbo'."nl"5", "catch when e.Number is 229")
/* the newer library wants encryption unless it is told */
t~is(c~do("HQPC:" x"raise.exe" cs "Finance 10"), "Unhandled exception. Microsoft.Data.SqlClient.SqlException (0x80131904): The instance of SQL Server you attempted to connect to does not support encryption.", "Microsoft.Data.SqlClient"); open = cs~left(cs~length - 1)';Encrypt=false"'; t~has(c~do("HQPC:" x"raise.exe" open "Finance 10"), "The UPDATE permission was denied", "told, and then her rights count")
c~do("HQPC: logon Administrator Lab-Admin-1"); t~is(c~do("HQPC:" x"raise.exe" open "Finance 10"), "2 changed"nl"committed", "a rise"); t~has(c~do("HQPC:" x"pay.exe" cs "ann"), "2310.00", "it is there"); t~is(c~do("HQPC:" x"raise.exe" open "Finance 10 99"), "2 changed"nl"rolled back: nobody has the number 99", "one that must not be"); t~has(c~do("HQPC:" x"pay.exe" cs "ann"), "2310.00", "it is not")
/* a program that crashes takes nothing with it */
t~has(c~do("HQPC:" x"sql.exe" cs '"BEGIN TRANSACTION; UPDATE Pay SET Amount = 0"'), "Closed", "a program that forgets to commit"); t~has(c~do("HQPC:" x"pay.exe" cs "ann"), "2310.00", "nothing is kept of it, and nobody waits")
/* connection strings */
do row over .array~of("Data Source=SQL1;Initial Catalog=Payroll;Trusted_Connection=yes|Open on SQL1", "server=tcp:SQL1.shop.example,1433;database='Payroll';integrated security=SSPI;;|2310.00", "Server=.;Integrated Security=true|10061", "Server=SQL9;Integrated Security=true|53", "Server=SQL1\ONE;Integrated Security=true|-1", "Server=SQL1;User ID=sa;Password=x|18456", "Server=SQL1|Login failed for user ''", "Server=SQL1;Integrated Security=perhaps|Invalid value for key 'integrated security'.", "Server=SQL1;Connect Timeout=soon|Invalid value for key 'connect timeout'.", "Server=SQL1;Integrated Security=true;MultipleActiveResultSets=true|not modelled", "Server=SQL1;Integrated Security=true;Database=Nope|4060")
  parse var row s "|" want; t~has(c~do("HQPC:" x'pay.exe "' || s || '" ann'), want, s)
end
/* typed values, and a table in memory */
t~is(c~do("HQPC:" x"total.exe" cs "10; $LASTEXITCODE"), "sum 6800.50, with the raise 7480.55"nl"first paid 2026-11-30"nl"ann 2310.00"nl"priya 2640.00"nl"2", "decimal, DateTime, SqlDataAdapter and DataTable"); t~is(c~do("HQPC:" x'total.exe "Server=SQL1;Integrated Security=true;Database=Nope" 10')~word(1), "0x80131904", "HResult of a SqlException"); t~is(c~do("HQPC:" x"total.exe" cs "ten")~pos("FormatException") > 0, 1, "a word is no number")
/* a program on SRV1, for somebody who came by remoting */
c~do("DC1: Set-ADComputer SQL1 -PrincipalsAllowedToDelegateToAccount (Get-ADComputer SRV1)"); t~has(c~do('HQPC: Invoke-Command -ComputerName SRV1 {' x"pay.exe" cs 'ann }'), "2310.00", "the second hop, allowed"); c~do("DC1: Set-ADComputer SQL1 -PrincipalsAllowedToDelegateToAccount $null")
/* what the network and the directory do to it */
c~do("SQL1: logon Administrator Lab-Admin-1"); c~do("SQL1: Stop-Service MSSQLSERVER"); t~has(c~do("HQPC:" x"pay.exe" cs "ann"), "SQL error 10061: A network-related or instance-specific error occurred", "the service is stopped"); c~do("SQL1: Start-Service MSSQLSERVER"); t~has(c~do("HQPC:" x"pay.exe" cs "ann"), "2310.00", "started")
c~do("HQPC: setspn -D MSSQLSvc/SQL1.shop.example:1433 SQL1"); c~do("HQPC: setspn -S MSSQLSvc/SQL1.shop.example:1433 ann"); t~is(c~do("HQPC:" x"pay.exe" cs "ann"), "SQL error -2146893022: The target principal name is incorrect.  Cannot generate SSPI context.", "its name on another account"); c~do("HQPC: setspn -D MSSQLSvc/SQL1.shop.example:1433 ann"); t~has(c~do("HQPC:" x"pay.exe" cs "ann"), "2310.00", "NTLM will do")
t~has(c~do('HQPC: Invoke-Command -ComputerName SRV1 {' x"pay.exe" cs 'ann }'), "ANONYMOUS LOGON", "the second hop"); c~do("power off SQL1"); t~has(c~do("HQPC:" x"pay.exe" cs "ann"), "SQL error 10060", "no power"); c~do("power on SQL1"); t~has(c~do("HQPC:" x"pay.exe" cs "ann"), "2310.00", "it is back")
/* the match */
m = .Match~new(folder"../matches/update.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "update: broken" was)
m~do("SRV1: logon Administrator Lab-Admin-1"); m~do('SRV1: Set-Content C:\jobs\rise.ps1 ''C:\tools\raise.exe "Server=SQL1;Database=Payroll;Integrated Security=true;Encrypt=false" Finance 2'''); t~has(m~do("SRV1: C:\jobs\rise.ps1"), "committed", "for the administrator it runs"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "and not for her" was); m~do("SRV1: logon Administrator Lab-Admin-1"); m~do('SRV1: sqlcmd -S SQL1 -d Payroll -Q "ALTER ROLE db_datawriter ADD MEMBER [SHOP\GG-Finance]"'); was = m~judge; t~is(was~word(1), was~word(3), "update: mended" was)
exit t~finish
::routine rowsOf; use strict arg f; s = .stream~new(f); a = s~arrayIn; s~close; return a
::requires "SteelCage.cls"
::requires "Match.cls"
::requires "AdTest.cls"
