/* test_memberlog.rex MODEL FOLDER - the security log of a PC and of a server:
   who signed on, how, and who was refused. Architecture: Tom Dyer.
   Code: Claude (Opus 5.6), 1 Jan 2027. */
parse arg model root .
t = .AdTest~new("memberlog"); call SysMkDir root; c = .SteelCage~fromFile(model, root); .local~cageOf = c; boss = "logon Administrator Lab-Admin-1"
/* at the keyboard */
c~do("HQPC: logon ann Wrong-1x"); c~do("HQPC: logon nobody1 Wrong-1x"); c~do("HQPC: logon ann Winter-2026x")
t~has(log("HQPC", "4624"), "unauthorized operation", "ann may not read it"); c~do("HQPC:" boss)
t~is(log("HQPC", "4624", "5 6 8 9 10 18"), "Administrator SHOP 2 User32 Kerberos 127.0.0.1 | ann SHOP 2 User32 Kerberos 127.0.0.1", "two came in, the last one first")
t~is(log("HQPC", "4625", "5 7 9 10"), "nobody1 0xc000006d 0xc0000064 2 | ann 0xc000006d 0xc000006a 2", "two did not: one has no such name, one the wrong password")
t~is(c~do("HQPC: (Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4624} -MaxEvents 1).Properties[4].Value"), c~do("DC1: (Get-ADUser Administrator).SID")~makeArray("0a"x)~lastItem~strip, "the SID is that of the directory")
t~is(c~do("HQPC: (Get-WinEvent -LogName Security -MaxEvents 1).MachineName"), "HQPC", "the log of this machine"); t~is(c~do("HQPC: @(Get-WinEvent -LogName Security -ComputerName DC1 | Where-Object { $_.Id -eq 4624 }).Count"), "0", "the controller's log is another one")
c~do("DC1: Disable-ADAccount ann"); c~do("HQPC: logon ann Winter-2026x"); c~do("DC1: Enable-ADAccount ann"); c~do("HQPC:" boss); t~is(log("HQPC", "4625", "5 7 9")~word(3), "0xc0000072", "a disabled account")
/* with stored credentials */
c~do("DC1: Stop-Service NTDS"); c~do("HQPC:" boss); t~is(log("HQPC", "4624", "4 5 8")~subWord(1, 3), "- Administrator 11", "type 11, and nobody there who knows the SID"); c~do("DC1: Start-Service NTDS"); c~do("HQPC:" boss)
/* over the network */
t~is(c~do("HQPC: Invoke-Command -ComputerName SRV1 { hostname }"), "SRV1", "a guest at the server"); c~do("SRV1:" boss); t~is(log("SRV1", "4624", "5 8 9 11 18"), "Administrator 2 User32 SRV1 127.0.0.1 | Administrator 3 Kerberos - 10.0.10.50", "type 3, and whence he came")
c~do("HQPC: logon ann Winter-2026x"); t~has(c~do("HQPC: Invoke-Command -ComputerName SRV1 { hostname }"), "denied", "ann may not work there"); t~is(log("SRV1", "4624", "5 8")~subWord(1, 2), "ann 3", "but the logon itself was good")
/* the database: by its name with Kerberos, by its address with NTLM */
c~do('HQPC: sqlcmd -S SQL1 -d Payroll -Q "SELECT 1"'); c~do('HQPC: sqlcmd -S 10.0.10.80 -d Payroll -Q "SELECT 1"'); c~do("SRV1:" boss)
r = c~do("SRV1: Invoke-Command -ComputerName SQL1 { Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4624} | ForEach-Object { $_.Properties[5].Value + ' ' + $_.Properties[8].Value + ' ' + $_.Properties[10].Value } }")~translate("|", "0a"x)
t~is(r~strip("B", "|")~changeStr("0d"x, ""), "Administrator 3 Kerberos|ann 3 NTLM|ann 3 Kerberos", "read at the server itself, through remoting")
/* putting the lab back, clearing */
lab = c~thing("HQPC")~lab; m = c~thing("HQPC")~client; n = m~log~string; f = lab~freeze; r = m~logon("Administrator", "Lab-Admin-1"); t~is(m~log~string <> n, 1, "one more"); lab~thaw(f); t~is(m~log~string, n, "the lab put back: the log too")
c~do("HQPC:" boss); c~do("HQPC: Clear-EventLog -LogName Security"); t~is(c~do("HQPC: @(Get-WinEvent -LogName Security).Id"), "1102", "cleared, and that is written"); t~is(log("HQPC", "1102", "1"), "Administrator", "with the name")
c~do("HQPC: restart"); c~do("HQPC:" boss); t~is(c~do("HQPC: (Get-WinEvent -LogName Security).Id")~translate(" ", "0a"x), "4672 4624 4647 1102", "a restart keeps the log")
/* who left, and when nobody could write it down */
c~do("HQPC: logoff"); c~do("HQPC: logon ann Winter-2026x"); c~do("HQPC: logoff"); c~do("HQPC:" boss); a = log("HQPC", "4624", "5 7"); z = log("HQPC", "4647", "1 3"); parse var a . "| ann" in .; parse var z "ann" gone .; t~is(gone, in, "ann came and went: one number for both"); t~is(log("HQPC", "4672", "1")~pos("ann"), 0, "she is no administrator"); t~has(log("HQPC", "4672", "1"), "Administrator", "he is")
n = log("HQPC", "4647", "1")~words; c~do("HQPC: logon ann Winter-2026x"); c~do("HQPC:" boss); t~is(log("HQPC", "4647", "1")~words - n, 4, "whoever is replaced at the keyboard is signed off")
n = log("HQPC", "4647", "1")~words; c~do("power off HQPC"); c~do("power on HQPC"); c~do("HQPC:" boss); t~is(log("HQPC", "4647", "1")~words, n, "the power went: a logon without an end")
c~do("HQPC: Invoke-Command -ComputerName SRV1 { hostname }"); c~do("SRV1:" boss); a = log("SRV1", "4634", "1 3 4"); t~is(a~word(1) a~word(3), "Administrator 3", "a guest leaves with 4634"); t~is(log("SRV1", "4624", "7 8")~pos(a~word(2) "3") > 0, 1, "with the number that he came with")
/* a visit at the database: it begins and ends, with one number */
c~do("HQPC: logon ann Winter-2026x"); c~do("HQPC: sqlcmd -S SQL1 -d Payroll -Q ""SELECT 1"""); sq = c~thing("SQL1")~client~log; p = pairs(sq); t~is(p~word(1), p~word(2), "ann came and went at SQL1"); t~is(p~word(3), "0", "nobody is left over")
c~do("HQPC: sqlcmd -S SQL1 -d Secret -Q ""SELECT 1"""); p = pairs(sq); t~is(p~word(3), "0", "a database that is not there: in, and out again")
c~do("HQPC: logon Administrator Lab-Admin-1"); c~do("DC1: New-ADUser zed -AccountPassword (ConvertTo-SecureString Winter-2026x -AsPlainText -Force) -Enabled $true")
line = .AdSqlLink~new(c~thing("HQPC")~client); t~is(line~open("SQL1", "Payroll"), 1, "a line that stays open"); p = pairs(sq); t~is(p~word(3), "1", "somebody is there"); c~do("power off SQL1"); t~is(pairs(sq)~word(3), "1", "the power went: he never left"); line~close; c~do("power on SQL1")
c~do("HQPC:" boss); line = .AdSqlLink~new(c~thing("HQPC")~client); ignore = line~open("SQL1", "Payroll"); c~do("SQL1:" boss); c~do("SQL1: Stop-Service MSSQLSERVER"); t~is(pairs(sq)~word(3), "1", "the service is stopped: who was there has left")
/* dates: the clock of the machine, and the last hour of the log */
t~is(c~do("HQPC: Get-Date -Format 'dd/MM/yyyy HH:mm:ss'"), .AdClock~shown(c~thing("HQPC")~client~time), "Get-Date is the time of the lab"); c~do("DC1: wait 3h"); c~do("HQPC:" boss); last = c~do("HQPC: @(Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4624; StartTime=(Get-Date).AddHours(-1)}).Count"); t~is(last, "1", "the last hour only")
c~do("HQPC: skew 7200"); t~is(c~do("HQPC: (Get-Date).Hour") - c~do("DC1: (Get-Date).Hour"), 2, "a wrong clock is wrong here too"); c~do("HQPC: skew 0")
/* real dates: compared, sorted, counted on */
t~is(c~do("DC1: $e = @(Get-WinEvent -LogName Security -MaxEvents 5); ($e | Sort-Object TimeCreated | Select-Object -First 1).TimeCreated -le $e[0].TimeCreated"), "True", "an event is older or younger than another"); t~is(c~do("DC1: (Get-ADUser ann -Properties PasswordLastSet).PasswordLastSet.AddDays(42).DayOfWeek"), "Monday", "and can be counted on")
t~has(c~do("HQPC: Get-WinEvent -FilterHashtable @{LogName='Security'; StartTime='28/12/2026'}"), "was not recognized as a valid DateTime", "day first is no date, as in PowerShell"); t~is(c~do("DC1: ""$((Get-ADUser ann -Properties whenCreated).whenCreated)"""), "12/28/2026 09:00:00", "in a text the month is first")
/* the match "Two places at once" */
m = .Match~new(filespec("L", model) || "../matches/twoplaces.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "twoplaces: broken" was)
m~do("SQL1: logon Administrator Lab-Admin-1"); r = m~do("SQL1: Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4624; StartTime='12/28/2026 20:00:00'; EndTime='12/29/2026 06:00:00'} | ForEach-Object { $_.Properties[5].Value + ' ' + $_.Properties[18].Value }"); t~is(r, "priya 10.0.10.60", "one visitor in the night, and from SRV1")
r = m~do("SRV1: Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4672; EndTime='12/29/2026 06:00:00'} | ForEach-Object { $_.Properties[1].Value }"); t~has(r, "tim", "and tim was there as an administrator")
m~do("DC1: Set-ADAccountPassword priya -Reset -NewPassword (ConvertTo-SecureString Fjord-2027-n -AsPlainText -Force)"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "the password alone is half of it" was); m~do("SRV1: Remove-LocalGroupMember Administrators tim"); was = m~judge; t~is(was~word(1), was~word(3), "twoplaces: mended" was)
if was~word(1) <> was~word(3) then do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300)~strip; end
exit t~finish
/* the fields NUMBERS of every event ID at PC, the last one first */
::routine log
  use strict arg pc, id, fields = "5"
  x = ""; do f over fields~makeArray(" "); x = x "+ ' ' + $_.Properties["f"].Value"; end
  r = .cageOf~do(pc": Get-WinEvent -FilterHashtable @{LogName='Security'; Id="id"} | ForEach-Object { ''" x "}")
  out = ""; do l over r~makeArray("0a"x); if l~strip <> "" then out = out "|" l~strip; end
  return out~strip~substr(3)
/* number of the last logon of type 3, number of the last end, and how many have no end */
::routine pairs
  use strict arg log
  in = .array~new; out = .set~new; last = "-"; gone = "-"
  do l over log~answer("EVENTS 0 -", .false); parse var l "EV" n when id ok f; v = f~strip~makeArray(".")
    if id = 4624 then if x2c(v[9]) = 3 then do; last = x2c(v[8]); in~append(last); end
    if id = 4634 then do; gone = x2c(v[4]); out~put(gone); end
  end
  left = 0; do x over in; if \out~hasIndex(x) then left = left + 1; end; return last gone left
::requires "Match.cls"
::requires "AdTest.cls"
::requires "AdSql.cls"
