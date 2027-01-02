/* test_mssql.rex -- v0.1-dev32: a SQL Server lookalike on a Windows Server of the room, and sqlcmd and Invoke-Sqlcmd on the
 * other machines, over the switch. The server is Ganger (package mssqlshim v0.1-dev3, lane mssql-front; NoSQLServer v0.94-dev19 behind T-SQL
 * and TDS 7.4), unchanged.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31.
 *   OFFICE  Windows 11           10.0.10.50   sqlcmd, Invoke-Sqlcmd
 *   SQL1    Windows Server 2022  10.0.10.60   the lookalike on port 1433
 *   web     Debian 12            10.0.10.40   sqlcmd
 * No real sqlcmd and no SQL Server was beside this test: the words and the widths of sqlcmd are from general knowledge; the
 * numbers and words of the errors are mssqlshim's, which took them from Microsoft's documentation.
 */
nl = "0a"x; passed = 0; failed = 0
sw = .CiscoSwitch~new
sw~cli(.array~of("enable", "configure terminal", "vlan 10", "exit", "interface range GigabitEthernet0/1 - 4", "switchport access vlan 10", "exit", "end"))
net = .Network~new("ROOM")
ho = .VirtualWindowsServer~new("OFFICE", "0200.5351.0001", "", 10); ho~setStatic("10.0.10.50", "255.255.255.0", "10.0.10.1", "")
hs = .VirtualWindowsServer~new("SQL1", "0200.5351.0002", "", 10); hs~setStatic("10.0.10.60", "255.255.255.0", "10.0.10.1", "")
hl = .VirtualLinux~new("web", "0200.5351.0003", "", 10); hl~setStatic("10.0.10.40", "255.255.255.0", "10.0.10.1", "")
net~add(sw); net~add(ho); net~add(hs); net~add(hl)
net~link(ho~port, sw~port(1), .NetworkConnector~fibre); cable = net~link(hs~port, sw~port(2), .NetworkConnector~fibre); net~link(hl~port, sw~port(3), .NetworkConnector~fibre)
room = .MachineRoom~new
office = room~windows(ho, "Windows 11 with PowerShell 7.4."); sql = room~windows(hs, "Windows Server 2022 with PowerShell 7.4."); web = room~linux(hl, "Debian 12 with bash.")
folder = SysTempFileName("/tmp/cage_mssql_????"); call SysMkDir folder
s = office~session; .local~s = s
odbc = "Sqlcmd: Error: Microsoft ODBC Driver 17 for SQL Server : "
say "before anything is installed or started"
call is "1 sqlcmd is not on a machine until it is put there", T('sqlcmd -S 10.0.10.60 -U sa -Q "select 1"')~abbrev("The term 'sqlcmd' is not recognized"), .true
.SqlCmd~install(office); .SqlCmd~install(web); .SqlServerModule~install(office)
call is "2 no server yet: the port is closed", T('sqlcmd -S 10.0.10.60 -U sa -Q "select 1"; $LASTEXITCODE'), odbc || "TCP Provider: No connection could be made because the target machine actively refused it." || nl || "." || nl || odbc || "Login timeout expired." || nl || odbc || "A network-related or instance-specific error has occurred while establishing a connection to SQL Server. Server is not found or not accessible. Check if instance name is correct and if SQL Server is configured to allow remote connections. For more information see SQL Server Books Online.." || nl || "1"
front = .MsSqlFront~new(sql, folder)
call is 3, T('Test-NetConnection 10.0.10.60 -Port 1433 | Select-Object -ExpandProperty TcpTestSucceeded'), "True"
say "sqlcmd from a Windows machine"
call is 4, T('sqlcmd -S 10.0.10.60 -U sa -Q "create database shop"; $LASTEXITCODE'), "0"
call is 5, T('sqlcmd -S 10.0.10.60 -U sa -d shop -Q "create table parts (id int identity primary key, name nvarchar(20) not null, qty int, price decimal(8,2)); insert into parts (name, qty, price) values (''bolt'', 10, 0.25), (''nut'', 25, 0.10), (''washer'', null, 0.05)"'), nl || "(3 rows affected)"
call is "6 the widths of the types; numbers stand right; NULL", T('sqlcmd -S 10.0.10.60 -U sa -d shop -Q "select id, name, qty, price from parts order by id"'), -
  "id          name                 qty         price     " || nl || "----------- -------------------- ----------- ----------" || nl || "          1 bolt                          10       0.25" || nl || "          2 nut                           25       0.10" || nl || "          3 washer                      NULL       0.05" || nl || nl || "(3 rows affected)"
call is 7, T('sqlcmd -S 10.0.10.60 -U sa -d shop -W -s "," -Q "select id, name, qty from parts order by id"'), "id,name,qty" || nl || "--,----,---" || nl || "1,bolt,10" || nl || "2,nut,25" || nl || "3,washer,NULL" || nl || nl || "(3 rows affected)"
call is 8, T('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -Q "select count(*) from parts" | Select-Object -First 1'), "3"
call is "9 the name of the server in a message is the server's own; without -b the exit code is 0", T('sqlcmd -S 10.0.10.60 -U sa -d shop -Q "select * from nothere"; $LASTEXITCODE'), "Msg 208, Level 16, State 1, Server SQL1, Line 1" || nl || "Invalid object name 'nothere'." || nl || "0"
call is 10, T('sqlcmd -S 10.0.10.60 -U sa -d shop -b -Q "insert into parts (name) values (null)"; $LASTEXITCODE'), "Msg 515, Level 16, State 1, Server SQL1, Line 1" || nl || "Cannot insert the value NULL into column 'name', table 'shop.dbo.parts'; column does not allow nulls. INSERT fails." || nl || "1"
call is 11, T('sqlcmd -S 10.0.10.60 -U sa -d nothere -Q "select 1"; $LASTEXITCODE'), odbc || 'Cannot open database "nothere" requested by the login. The login failed..' || nl || odbc || "Login failed for user 'sa'.." || nl || "1"
call is "12 a port after a comma is one word, with quotes and without (as PowerShell 7.4.6 hands it over)", T('sqlcmd -S 10.0.10.60,1433 -U sa -h -1 -W -Q "select 40 + 1" | Select-Object -First 1') "/" T('sqlcmd -S "10.0.10.60,1433" -U sa -h -1 -W -Q "select 41 + 1" | Select-Object -First 1'), "41 / 42"
call is 13, T('$rows = sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -s "|" -Q "select name, qty from parts where qty > 5 order by qty desc"; $rows[0]; ($rows[0] -split "\|")[1]'), "nut|25" || nl || "25"
say "what Ganger v0.1-dev3 brought (v0.1-dev33 of this package pins it)"
call is "13a a text is found whatever its case, as SQL Server's usual collation does", T('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -Q "select id from parts where name = ''BOLT''" | Select-Object -First 1'), "1"
call is "13b arithmetic in a WHERE", T('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -Q "select name from parts where qty * price > 2.4 order by id" | Select-Object -First 2'), "bolt" || nl || "nut"
call is "13c the server says what it is", T('sqlcmd -S 10.0.10.60 -U sa -h -1 -W -Q "select @@version" | Select-Object -First 1')~abbrev("Microsoft SQL Server 2019 (RTM) - 15.0.2000.5 (X64) Ganger (mssqlshim 0.1-dev32) on NoSQLServer"), .true
say "a script file: sqlcmd -i (v0.1-dev36)"
crlf = "0d0a"x
office~world~mkdir("C:\sql")
office~world~file("C:\sql\setup.sql", "-- the stock table" || crlf || "create table stock (id int identity primary key, item nvarchar(20) not null, qty int not null)" || crlf || "GO" || crlf || "insert into stock (item, qty) values ('$(FIRST)', 5)" || crlf || "go 2" || crlf || "declare @n int" || crlf || "set @n = (select count(*) from stock)" || crlf || "select @n as rows_now" || crlf || "GO" || crlf || ":setvar LIMIT 4" || crlf || "select item, qty from stock where qty > $(LIMIT) order by id" || crlf)
call is "13d batches at GO, GO 2 runs a batch twice, -v gives $(FIRST), :setvar gives $(LIMIT); one line to the server for all", T('sqlcmd -S 10.0.10.60 -U sa -d shop -W -i C:\sql\setup.sql -v FIRST=hammer'), -
  nl || "(1 rows affected)" || nl || nl || "(1 rows affected)" || nl || "rows_now" || nl || "--------" || nl || "2" || nl || nl || "(1 rows affected)" || nl || "item qty" || nl || "---- ---" || nl || "hammer 5" || nl || "hammer 5" || nl || nl || "(2 rows affected)"
office~world~file("C:\sql\two.sql", "select * from nothere" || crlf || "GO" || crlf || "select count(*) as n from stock" || crlf || "GO" || crlf)
call is "13e an error in a batch: the next batch still runs, and the exit code is 0", T('sqlcmd -S 10.0.10.60 -U sa -d shop -W -i C:\sql\two.sql; "exit $LASTEXITCODE"'), "Msg 208, Level 16, State 1, Server SQL1, Line 1" || nl || "Invalid object name 'nothere'." || nl || "n" || nl || "-" || nl || "2" || nl || nl || "(1 rows affected)" || nl || "exit 0"
call is "13f with -b the script ends at the first error, exit code 1", T('sqlcmd -S 10.0.10.60 -U sa -d shop -W -b -i C:\sql\two.sql; "exit $LASTEXITCODE"'), "Msg 208, Level 16, State 1, Server SQL1, Line 1" || nl || "Invalid object name 'nothere'." || nl || "exit 1"
call is "13g a variable that nobody gave", T('sqlcmd -S 10.0.10.60 -U sa -d shop -i C:\sql\setup.sql | Select-Object -Last 1; "exit $LASTEXITCODE"'), "'FIRST' scripting variable not defined." || nl || "exit 1"
call is "13h -o: the answer goes to a file", T('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -Q "select count(*) from stock" -o C:\sql\count.txt; "[" + (Get-Content C:\sql\count.txt)[0] + "]"'), "[2]"
call is "13i a file that is not there; -i and -Q together", T('sqlcmd -S 10.0.10.60 -U sa -i C:\sql\nothere.sql; $LASTEXITCODE') "/" T('sqlcmd -S 10.0.10.60 -U sa -i C:\sql\two.sql -Q "select 1"'), "Sqlcmd: Error: Error occurred while opening or operating on file C:\sql\nothere.sql (Reason: The system cannot find the file specified)." || nl || "1 / Sqlcmd: The -i and the -Q/-q options are mutually exclusive."
call is "13j a variable in -Q too (in single quotes: PowerShell itself reads $( ) in double quotes)", T("sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -v WHAT=hammer -Q 'select count(*) from stock where item = ''$(WHAT)''' | Select-Object -First 1"), "2"
office~world~file("C:\sql\colon.sql", ":connect other" || crlf)
call is "13k a line of sqlcmd that is not modelled: nothing is sent", T('sqlcmd -S 10.0.10.60 -U sa -i C:\sql\colon.sql'), "virtual PowerShell: sqlcmd: the line :connect of a script is not modelled"
web~world~file("/home/user/q.sql", "select item from stock where id = 1" || nl || "go" || nl || ":on error exit" || nl || "select * from nothere" || nl || "go" || nl || "select 'never'" || nl || "go" || nl)
r = web~run('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -i /home/user/q.sql; echo "exit $?"'); call is "13l on a Linux machine; :on error exit", r~out, "hammer" || nl || nl || "(1 rows affected)" || nl || "Msg 208, Level 16, State 1, Server SQL1, Line 1" || nl || "Invalid object name 'nothere'." || nl || "exit 1" || nl
r = web~run('sqlcmd -S 10.0.10.60 -U sa -i nothere.sql'); call is "13m", r~out, "Sqlcmd: Error: Error occurred while opening or operating on file nothere.sql (Reason: No such file or directory)." || nl
say "what Ganger v0.1-dev6 brought: the order of the wire, the line of an error, SET NOCOUNT ON (v0.1-dev37)"
call is "13n a count and a table with as many rows: the count of the INSERT stands first, as the server sent it", T('sqlcmd -S 10.0.10.60 -U sa -d shop -W -Q "create table pair (n int not null); insert into pair (n) values (1), (2); select n from pair order by n"'), nl || "(2 rows affected)" || nl || "n" || nl || "-" || nl || "1" || nl || "2" || nl || nl || "(2 rows affected)"
call is "13o SET NOCOUNT ON takes the counts away", T('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -Q "set nocount on; insert into pair (n) values (3); select count(*) from pair"'), "3"
office~world~file("C:\sql\lines.sql", "select n from pair where n = 1" || crlf || crlf || "select * from nothere" || crlf || "GO" || crlf || "select 2 as two" || crlf || "select * from nowhere" || crlf || "GO" || crlf)
call is "13p the line of an error is its line in the batch", T('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -i C:\sql\lines.sql'), "1" || nl || nl || "(1 rows affected)" || nl || "Msg 208, Level 16, State 1, Server SQL1, Line 3" || nl || "Invalid object name 'nothere'." || nl || "2" || nl || nl || "(1 rows affected)" || nl || "Msg 208, Level 16, State 1, Server SQL1, Line 2" || nl || "Invalid object name 'nowhere'."
say ":r, -q and the prompt of sqlcmd (v0.1-dev38)"
office~world~file("C:\sql\part.sql", "select 'from the part' as part" || crlf || "GO" || crlf || "select $(NR) as nr" || crlf)
office~world~file("C:\sql\whole.sql", ':setvar NR 7' || crlf || ':r C:\sql\part.sql' || crlf || "GO" || crlf)
call is "13q :r reads a file into the script, its GO and variables with it", T('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -i C:\sql\whole.sql'), "from the part" || nl || nl || "(1 rows affected)" || nl || "7" || nl || nl || "(1 rows affected)"
office~world~file("C:\sql\lost.sql", "select 1" || crlf || "GO" || crlf || ":r C:\sql\nothere.sql" || crlf || "select 2" || crlf)
call is "13r :r of a file that is not there ends the script after the batches before it", T('sqlcmd -S 10.0.10.60 -U sa -h -1 -W -i C:\sql\lost.sql; "exit $LASTEXITCODE"'), "1" || nl || nl || "(1 rows affected)" || nl || "Sqlcmd: Error: Error occurred while opening or operating on file C:\sql\nothere.sql (Reason: The system cannot find the file specified)." || nl || "exit 1"
office~world~file("C:\sql\loop.sql", ":r C:\sql\loop.sql" || crlf)
call is "13s a file that reads itself", T('sqlcmd -S 10.0.10.60 -U sa -i C:\sql\loop.sql'), "virtual PowerShell: sqlcmd: more than 8 files read one inside another by :r is not modelled"
call is "13t sqlcmd alone opens a prompt", T('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W') s~prompt, " 1> "
call is "13u a line waits for GO; the number is that of the line", T('select name from parts') s~prompt T('where id = 2') s~prompt, " 2>   3> "
call is "13v GO sends the batch and the numbers start again", T('go') s~prompt, "nut" || nl || nl || "(1 rows affected) 1> "
call is "13w an empty line is a line; reset throws the batch away", T('') s~prompt T('select 99') s~prompt T('reset') s~prompt, " 2>   3>   1> "
ignore = T('select * from nothere')
call is "13x an error, and the prompt goes on", T('go') s~prompt, "Msg 208, Level 16, State 1, Server SQL1, Line 1" || nl || "Invalid object name 'nothere'. 1> "
call is "13y :r at the prompt reads lines into the batch; a variable and a missing file", T(':setvar NR 5') s~prompt T(':r C:\sql\part.sql') s~prompt, " 1>  from the part" || nl || nl || "(1 rows affected) 2> "
call is "13z then GO", T('GO'), "5" || nl || nl || "(1 rows affected)"
call is "13aa", T(':r nothere.sql') s~prompt, "Sqlcmd: Error: Error occurred while opening or operating on file nothere.sql (Reason: The system cannot find the file specified). 1> "
call is "13bb what is not modelled at the prompt is said and nothing is lost", T(':connect other') T('!! dir'), "virtual sqlcmd: the line :connect is not modelled virtual sqlcmd: the command !! is not modelled"
call is "13cc exit leaves the prompt; the shell is back", T('exit') s~prompt~abbrev("PS "), " 1"
call is "13dd -q runs its query and stays", T('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -q "select 40 + 2"') s~prompt, "42" || nl || nl || "(1 rows affected) 1> "
ignore = T('quit')
call is "13ee where nobody can type, there is no prompt: a pipe, a list, a script", T('"select 1" | sqlcmd -S 10.0.10.60 -U sa') "/" (T('sqlcmd -S 10.0.10.60 -U sa; "after"')~pos("virtual PowerShell: sqlcmd: no -Q and no -i where nobody can type") > 0), "virtual PowerShell: sqlcmd: no -Q and no -i where nobody can type (the prompt of sqlcmd in a pipe, a script or a list of commands) is not modelled / 1"
w = web~session
p = w~execute('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W'); call is "13ff on a Linux machine", p w~prompt, " 1> "
ignore = w~execute('select name from parts where id = 1'); call is "13gg", w~execute('go')~strip("T", nl), "bolt" || nl || nl || "(1 rows affected)"
ignore = w~execute('exit'); call is "13hh exit leaves sqlcmd, not the shell", w~prompt~pos("web:") > 0, .true
ignore = T('sqlcmd -S 10.0.10.60 -U sa')
ignore = cable~injectFault("link-down", "")
ignore = T('select 1')
call is "13ii the cable is pulled while the prompt is open", T('go')~pos("Communication link failure") > 0, .true
ignore = cable~clearFault("")
call is "13jj and the shell is back", s~prompt~abbrev("PS "), .true
say "Invoke-Sqlcmd"
call is 14, T('Invoke-Sqlcmd -ServerInstance 10.0.10.60 -Username sa -Database shop -Query "select id, name, qty from parts order by id"'), nl || "id name   qty" || nl || "-- ----   ---" || nl || " 1 bolt    10" || nl || " 2 nut     25" || nl || " 3 washer    "
call is "15 rows are objects: numbers are numbers", T('$r = Invoke-Sqlcmd -ServerInstance 10.0.10.60 -Username sa -Database shop -Query "select name, qty from parts where qty > 5"; $r.Count; $r[0].name; ($r | Measure-Object qty -Sum).Sum'), "2" || nl || "bolt" || nl || "35"
call is 16, T('Invoke-Sqlcmd -ServerInstance 10.0.10.60 -Username sa -Database shop -Query "select * from nothere"'), "Invoke-Sqlcmd: Invalid object name 'nothere'." || nl || " Msg 208, Level 16, State 1, Procedure , Line 1."
call is 17, T('try { Invoke-Sqlcmd -ServerInstance 10.0.10.60 -Username sa -Database shop -Query "select * from nothere" } catch { "caught: " + $_.Exception.Message.Split([char]10)[0] }'), "caught: Invoke-Sqlcmd: Invalid object name 'nothere'."
call is 18, T('Invoke-Sqlcmd -ServerInstance 10.0.10.60 -Username sa -Database shop -Query "update parts set qty = 0 where name = ''washer''"; (Invoke-Sqlcmd -ServerInstance 10.0.10.60 -Username sa -Database shop -Query "select qty from parts where id = 3").qty'), "0"
say "sqlcmd from a Linux machine"
r = web~run('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -Q "select name from parts where id = 2" | head -1'); call is 19, r~out || r~err, "nut" || nl
r = web~run('n=$(sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -Q "select count(*) from parts" | head -1); echo "there are $n parts"'); call is 20, r~out, "there are 3 parts" || nl
r = web~run('sqlcmd -S 10.0.10.99 -U sa -Q "select 1" | head -1; sqlcmd -S 10.0.10.60 -U sa -b -Q "select * from nothere" > /dev/null; echo $?'); call is 21, r~out, odbc || "TCP Provider: Error code 0x2746" || nl || "1" || nl
say "accounts"
front~server~logins = .directory~new~~put("secret", "ann")
call is 22, T('sqlcmd -S 10.0.10.60 -U ann -P wrong -Q "select 1"; $LASTEXITCODE'), odbc || "Login failed for user 'ann'.." || nl || "1"
call is 23, T('sqlcmd -S 10.0.10.60 -U ann -P secret -h -1 -W -Q "select suser_sname()" | Select-Object -First 1'), "ann"
front~server~logins = .nil
say "the cable and the server"
ignore = cable~injectFault("link-down", "")
call is "24 the cable is out", T('sqlcmd -S 10.0.10.60 -U sa -Q "select 1" | Select-Object -First 1'), odbc || "TCP Provider: A connection attempt failed because the connected party did not properly respond after a period of time, or established connection failed because connected host has failed to respond."
ignore = cable~clearFault("")
call is "25 the cable is back: the rows are still there", T('sqlcmd -S 10.0.10.60 -U sa -d shop -h -1 -W -Q "select count(*) from parts" | Select-Object -First 1'), "3"
say "not modelled, and said"
call is 26, T('sqlcmd -S 10.0.10.60 -Q "select 1"'), "virtual PowerShell: sqlcmd: no -U, a login by the Windows account (Ganger, the lookalike, has no such login yet) is not modelled"
call is 27, T('sqlcmd -S 10.0.10.60 -E -Q "select 1"')~abbrev("virtual PowerShell: sqlcmd: -E, a login by the Windows account") T('sqlcmd -S SQL1\PROD -U sa -Q "select 1"'), "1 virtual PowerShell: sqlcmd: a named instance (SQL1\PROD) is not modelled"
call is 28, T('Invoke-Sqlcmd -ServerInstance 10.0.10.60 -Database shop -Query "select 1"')~abbrev("virtual PowerShell: Invoke-Sqlcmd without -Username, a login by the Windows account"), .true
r = web~run('sqlcmd -S 10.0.10.60 -U sa -q "select 1"'); call is 29, r~status ((r~out || r~err)~pos("not modelled") > 0), "126 1"
front~stop
call is "30 the server is stopped", T('sqlcmd -S 10.0.10.60 -U sa -Q "select 1" | Select-Object -First 1'), odbc || "TCP Provider: No connection could be made because the target machine actively refused it."
say passed "passed," failed "failed"
if failed > 0 then exit 1
exit 0
is: procedure expose passed failed
  use arg n, got, want
  if got == want then passed = passed + 1
  else do; failed = failed + 1; say "FAILED" n; say "   got:" got; say "   not:" want; end
  return
T: return .local~s~execute(arg(1))~strip("T", "0a"x)
::requires "CageMsSql.cls"
