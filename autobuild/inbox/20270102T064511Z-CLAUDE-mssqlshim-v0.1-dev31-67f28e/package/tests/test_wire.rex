/* test_wire.rex - the lookalike over TDS, with the client of this package on a real socket.
 * The same statements were run with a client that is not ours (python-tds 1.17.1): tests/witness/.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026.      usage: rexx test_wire.rex [port] */
parse arg port
if port = "" then port = 14000 + random(1, 900)
root = SysTempFileName("/tmp/mssqlshim-wire-??????")
.local~checks = 0; .local~bad = 0
server = .TdsServer~new(root, "127.0.0.1", port); server~quiet = .true
server~start("serve")
call SysSleep 0.7
say "login"
c = .TdsClient~new("127.0.0.1", port)
r = c~login("sa", "any password", "")
call check "a login is taken, and the database is master", r~ok & r~database == "master", r~database
call check "the server says so as SQL Server does (5701, 5703)", r~infos~items = 2 & r~infos[1]~number = 5701 & r~infos[1]~message == "Changed database context to 'master'.", r~infos~items
x = .TdsClient~new("127.0.0.1", port); r = x~login("sa", "", "Nowhere"); call check "a database that is not there: 4060, then 18456", \r~ok & r~errors[1]~number = 4060 & r~errors[2]~number = 18456, r~errors~items; x~close
say "every type there and back"
r = c~query("CREATE DATABASE Wire"); r = c~query("USE Wire"); call check "USE changes the database of the line", r~ok & r~database == "Wire", r~database
r = c~query("CREATE TABLE T (Id INT IDENTITY PRIMARY KEY, Name NVARCHAR(20) NOT NULL, Amt DECIMAL(10,2), Made DATETIME2, Old DATETIME, Flag BIT, G UNIQUEIDENTIFIER, F FLOAT, D DATE, Big BIGINT, Small SMALLINT, Tiny TINYINT, Note NVARCHAR(MAX), Fix CHAR(3), M MONEY, Tm TIME)")
call check "CREATE TABLE: no error, no count", r~ok & r~counts~items = 0, r~errors~items r~counts~items
r = c~query("INSERT INTO T (Name, Amt, Made, Old, Flag, G, F, D, Big, Small, Tiny, Note, Fix, M, Tm) VALUES (N'Zoë € 𝄞', -12.5, '2026-12-31 04:05:06.1234567', '2026-12-31 04:05:06.123', 1, 'A0EEBC99-9C0B-4EF8-BB6D-6BB9BD380A11', -0.375, '2026-02-28', -9000000000, -5, 200, '" || copies("long ", 2000) || "', 'ab', 1234.5, '23:59:58.5')")
call check "INSERT says 1 row", r~ok & r~counts[1] = 1, r~counts~makeString("L", ",")
r = c~query("SELECT * FROM T")
types = .array~new; names = .array~new; do col over r~results[1]["columns"]; types~append(col~type); names~append(col~name); end
call check "the names of the columns", names~makeString("L", " ") == "Id Name Amt Made Old Flag G F D Big Small Tiny Note Fix M Tm", names~makeString("L", " ")
call check "the types of the columns", types~makeString("L", " ") == "INT NVARCHAR DECIMAL DATETIME2 DATETIME BIT UNIQUEIDENTIFIER FLOAT DATE BIGINT SMALLINT TINYINT NVARCHAR VARCHAR MONEY TIME", types~makeString("L", " ")
row = r~rows[1]
want = .array~of(1, "Zoë € 𝄞", "-12.50", "2026-12-31 04:05:06.1234567", "2026-12-31 04:05:06.123", 1, "A0EEBC99-9C0B-4EF8-BB6D-6BB9BD380A11", "-0.375", "2026-02-28", "-9000000000", -5, 200, copies("long ", 2000), "ab ", "1234.5000", "23:59:58.5000000")
do i = 1 to want~items
  call check "column" names[i] "comes back as it went in", row[i] == want[i], row[i]~left(60)
end
col = r~results[1]["columns"]; call check "Id is marked IDENTITY and not nullable; Amt is nullable", col[1]~identity & \col[1]~nullable & col[3]~nullable, col[1]~identity col[1]~nullable col[3]~nullable
r = c~query("INSERT INTO T (Name) VALUES ('nulls'); SELECT Amt, Made, Old, Flag, G, F, D, Big, Small, Tiny, Note, Fix, M, Tm FROM T WHERE Id = 2")
n = 0; do v over r~rows[1]; if v == .nil then n += 1; end; call check "NULL in every type", r~rows[1]~size = 14 & n = 14, n
say "several results, many rows, errors"
r = c~query("SELECT 1 AS A; SELECT 'two' AS B, 3 AS C"); call check "two results in one answer", r~results~items = 2 & r~results[2]["rows"][1][1] == "two" & r~counts~items = 2, r~results~items
list = .array~new; do i = 1 to 300; list~append("('row " || i || "')"); end
r = c~query("INSERT INTO T (Name) VALUES" list~makeString("L", ", ")); call check "300 rows in one statement (a message of many packets)", r~ok & r~counts[1] = 300, r~counts~makeString("L", ",")
r = c~query("SELECT Id, Name, Note FROM T ORDER BY Id"); call check "302 rows come back over many packets", r~rows~items = 302 & r~rows[302][2] == "row 300", r~rows~items
r = c~query("SELECT * FROM Nope"); f = r~errors[1]; call check "an error has SQL Server's number, class and words", f~number = 208 & f~severity = 16 & f~message == "Invalid object name 'Nope'.", f~number f~message
r = c~query("INSERT INTO T (Name) VALUES (NULL); SELECT 'after' AS A"); call check "after a refused row the batch goes on", r~errors[1]~number = 515 & r~rows[1][1] == "after", r~errors~items
r = c~query("SELECT 1"); call check "after an error the line is good", r~value = 1, r~value
say "sp_executesql with parameters"
r = c~execute("SELECT Name, @n + 1 AS X, @t AS T, @d AS D, @b AS B, @big AS G FROM T WHERE Id = @n", .array~of(.array~of("@n", "INT", 1), .array~of("@t", "NVARCHAR", "007"), .array~of("@d", "DECIMAL", "-12.25"), .array~of("@b", "BIT", 1), .array~of("@big", "BIGINT", 9000000000)))
call check "the answer, with a return status of 0", r~ok & r~returnStatus = 0 & r~rows[1]~makeString("L", "|") == "Zoë € 𝄞|2|007|-12.2500000000|1|9000000000", r~rows[1]~makeString("L", "|")
r = c~execute("INSERT INTO T (Name) VALUES (@name)", .array~of(.array~of("@name", "NVARCHAR", "O'Brien; DROP T")))
r = c~query("SELECT COUNT(*) FROM T WHERE Name = 'O''Brien; DROP T'"); call check "a parameter is a value, whatever is in it", r~value = 1, r~value
r = c~execute("SELECT @x", .array~of(.array~of("@x", "NVARCHAR", .nil))); call check "a NULL parameter", r~ok & r~rows[1][1] == .nil, r~ok
r = c~execute("SELECT * FROM Nope"); call check "an error inside sp_executesql", r~errors[1]~number = 208, r~errors~items
say "transactions by the client's own requests"
c2 = .TdsClient~new("127.0.0.1", port); r = c2~login("eve", "", "Wire"); call check "a second line, straight into a database", r~ok & r~database == "Wire", r~database
server~house~lockSeconds = 0.5
r = c~begin; call check "begin", r~ok, r~errors~items
r = c~query("DELETE FROM T WHERE Id > 2"); call check "a delete inside", r~counts[1] = 301, r~counts~makeString("L", ",")
r = c2~query("SELECT COUNT(*) FROM T"); call check "the other line waits, then gets 1222", r~errors~items = 1 & r~errors[1]~number = 1222, r~errors~items
r = c~rollback; call check "rollback", r~ok, r~errors~items
r = c2~query("SELECT COUNT(*) FROM T"); call check "the other line sees all rows again", r~value = 303, r~value
r = c~begin; r = c~query("DELETE FROM T WHERE Id > 2"); r = c~commit; call check "commit", r~ok, r~errors~items
r = c2~query("SELECT COUNT(*) FROM T"); call check "the other line sees the commit", r~value = 2, r~value
r = c~query("BEGIN TRAN; DELETE FROM T"); c~close; call SysSleep 0.5
r = c2~query("SELECT COUNT(*) FROM T"); call check "a line that is cut takes its open work with it, and the lock", r~ok & r~value = 2, r~value
say "what a real .NET client needs (v0.1-dev4, after the trial of lane rexxmas-dotnet)"
n = .TdsClient~new("127.0.0.1", port); r = n~login("sa", "x", "Wire")
call check "the login answer gives the collation (ENVCHANGE 7)", r~collation == .TdsWire~collation, r~collation~c2x
r = n~query("CREATE TABLE N (Id INT IDENTITY PRIMARY KEY, Flag BIT NOT NULL, Big BIGINT NOT NULL, Sm SMALLINT NOT NULL, Ty TINYINT NOT NULL, F FLOAT NOT NULL, Old DATETIME NOT NULL, Opt INT, Name VARCHAR(10) NOT NULL, Fix CHAR(3))")
call check "CREATE TABLE N", r~ok, r~errors~items
r = n~query("INSERT INTO N (Flag, Big, Sm, Ty, F, Old, Opt, Name, Fix) VALUES (1, 9000000000, -7, 200, 2.5, '2026-12-31 06:07:08', NULL, 'Zoë €', 'ab')")
r = n~query("SELECT * FROM N")
codes = .array~new; do col over r~results[1]["columns"]; codes~append(col~code~d2x); end
call check "NOT NULL columns come in the fixed types, the others in the nullable ones", codes~makeString("L", " ") == "38 32 7F 34 30 3E 3D 26 A7 AF", codes~makeString("L", " ")
row = r~rows[1]
call check "and their values are read", row[1] = 1 & row[2] = 1 & row[3] = 9000000000 & row[4] = -7 & row[5] = 200 & row[6] = 2.5 & row[7]~left(19) == "2026-12-31 06:07:08" & row[8] == .nil, row[1] row[2] row[3] row[4] row[5] row[6] row[7] row[8]
call check "a VARCHAR goes as one byte for a character (Windows-1252) and comes back whole", row[9] == "Zoë €" & row[10] == "ab ", "[" || row[9] || "] [" || row[10] || "]"
r = n~query("SELECT a.Id, b.Id FROM N a LEFT JOIN N b ON b.Opt = a.Id")
codes = .array~new; do col over r~results[1]["columns"]; codes~append(col~code~d2x); end
call check "a NOT NULL column that an outer join leaves empty comes as nullable, with its NULL", codes~makeString("L", " ") == "38 26" & r~rows[1][1] = 1 & r~rows[1][2] == .nil, codes~makeString("L", " ")
r = n~query("INSERT INTO N (Flag, Big, Sm, Ty, F, Old, Name) VALUES (0, 1, 1, 1, 1, '2026-01-01', 'b'); SELECT SCOPE_IDENTITY()")
col = r~results[1]["columns"][1]
call check "SCOPE_IDENTITY() is NUMERIC(38,0), as SQL Server gives it", col~type == "DECIMAL" & col~precision = 38 & col~scale = 0 & r~rows[1][1] = 2, col~type col~precision col~scale
say "statements by handle: sp_prepexec, sp_execute, sp_unprepare, sp_prepare"
r = n~prepare("SELECT Name FROM N WHERE Id = @id", .array~of(.array~of("@id", "INT", 1)))
h = .nil; if r~returnValues~items > 0 then h = r~returnValues[1]
call check "sp_prepexec gives a handle and the rows", r~ok & h \== .nil & r~rows~items = 1 & r~rows[1][1] == "Zoë €", r~errors~items h
r = n~run(h, .array~of(.array~of("@id", "INT", 2)))
call check "sp_execute runs it again with a new value", r~ok & r~rows~items = 1 & r~rows[1][1] == "b", r~errors~items
r = n~run(h, .array~of(.array~of("", "INT", 1)))
call check "sp_execute with a value that has no name: by its place", r~ok & r~rows[1][1] == "Zoë €", r~errors~items
r = n~forget(h); call check "sp_unprepare", r~ok, r~errors~items
r = n~run(h, .array~of(.array~of("@id", "INT", 2)))
call check "after that the handle is not known: 8179", \r~ok & r~errors[1]~number = 8179, r~errors~items
r = n~prepare("INSERT INTO N (Flag, Big, Sm, Ty, F, Old, Name) VALUES (0, @b, 1, 1, 1, '2026-01-01', @n)", .array~of(.array~of("@b", "BIGINT", 5), .array~of("@n", "NVARCHAR", "c")), .false)
h2 = .nil; if r~returnValues~items > 0 then h2 = r~returnValues[1]
call check "sp_prepare gives a handle and runs nothing", r~ok & h2 \== .nil & h2 \= h & r~counts~items = 0, h2 r~counts~items
r = n~run(h2, .array~of(.array~of("@b", "BIGINT", 5), .array~of("@n", "NVARCHAR", "c")))
call check "sp_execute of an INSERT says 1 row", r~ok & r~counts[1] = 1, r~counts~makeString("L", ",")
r = n~query("DECLARE @v INT = 5; SELECT @v"); r = n~query("SELECT @v")
call check "a variable lives for one batch: 137 in the next", \r~ok & r~errors[1]~number = 137, r~errors~items
n~close
say "v0.1-dev6: the order of what came, the line of an error, SET NOCOUNT ON, a line that is open already"
e = .TdsClient~new("127.0.0.1", port); r = e~login("sa", "x", "Wire")
r = e~query("CREATE TABLE E (Id INT IDENTITY PRIMARY KEY, Name NVARCHAR(10) NOT NULL)")
r = e~query("INSERT INTO E (Name) VALUES ('a'), ('b'); SELECT Name FROM E; PRINT 'hello'; INSERT INTO E (Name) VALUES (NULL); DELETE FROM E WHERE Id = 1")
kinds = ""; do ev over r~events; kinds = kinds ev~kind; end
call check "events: all of it in the order it came", kinds~strip == "COUNT TABLE COUNT INFO ERROR COUNT", kinds
call check "an event holds its item", r~events[1]~item = 2 & r~events[2]~item["rows"]~items = 2 & r~events[4]~item~message == "hello" & r~events[5]~item~number = 515 & r~events[6]~item = 1, r~events[1]~item
server~name = "SQL1"
r = e~query("SELECT 1" || "0A"x || "0A"x || "-- a comment" || "0A"x || "SELECT * FROM Nope")
call check "an error says the line of its statement, and the server", \r~ok & r~errors[1]~number = 208 & r~errors[1]~line = 4 & r~errors[1]~server == "SQL1", r~errors[1]~line r~errors[1]~server
r = e~query("SELEC 1")
call check "an error in the first line says line 1", r~errors[1]~line = 1, r~errors[1]~line
server~name = "MSSQLSHIM"
r = e~query("SET NOCOUNT ON; SELECT Name FROM E; INSERT INTO E (Name) VALUES ('c')")
call check "after SET NOCOUNT ON the rows come and no count, for SELECT and INSERT", r~ok & r~rows~items = 1 & r~counts~items = 0, r~rows~items r~counts~items
r = e~query("SELECT Name FROM E")
call check "NOCOUNT stays on for the line", r~rows~items = 2 & r~counts~items = 0, r~counts~items
r = e~query("SET NOCOUNT OFF; SELECT Name FROM E")
call check "SET NOCOUNT OFF gives the count again", r~counts~items = 1 & r~counts[1] = 2, r~counts~items
e~close
raw = .Socket~new; call check "a socket of our own", raw~connect(.InetAddress~new("127.0.0.1", port)) >= 0, "no"
w = .TdsClient~new(.Wrapped~new(raw)); r = w~login("sa", "x", "Wire")
call check "TdsClient on a line that is open already (any object with send, recv, close)", r~ok & r~database == "Wire", r~errors~items
r = w~query("SELECT COUNT(*) FROM E"); call check "and it reads through it", r~value = 2, r~value; w~close
say "system procedures by name (v0.1-dev10)"
p = .TdsClient~new("127.0.0.1", port); r = p~login("sa", "x", "Wire")
r = p~call("sp_who")
call check "sp_who by RPC name: nine columns, one row, this line", r~ok & r~rows~items = 1 & r~results[1]["columns"]~items = 9 & r~rows[1][4]~strip == "sa" & r~rows[1][7]~strip == "Wire", r~errors~items r~rows~items
r = p~call("sys.sp_tables", .array~of(.array~of("@table_name", "NVARCHAR", "E")))
call check "sp_tables by name, with a parameter", r~ok & r~rows~items = 1 & r~rows[1][3] == "E", r~errors~items r~rows~items
r = p~call("sp_columns", .array~of(.array~of("", "NVARCHAR", "E")))
call check "sp_columns by name, the parameter by position", r~ok & r~rows~items > 0 & r~results[1]["columns"]~items = 19, r~errors~items r~rows~items
r = p~call("sp_helpdb")
call check "sp_helpdb by name", r~ok & r~rows~items >= 2, r~errors~items r~rows~items
r = p~call("sp_nothing"); call check "another procedure is still 2812", \r~ok & r~errors[1]~number = 2812, r~errors~items
r = p~query("SELECT COUNT(*) FROM E"); call check "and the line goes on", r~ok & r~value = 2, r~value
say "RAISERROR and THROW over the wire (v0.1-dev14)"
r = p~query("SELECT 1 AS A;" || "0A"x || "RAISERROR('%s: %d left', 14, 7, 'stock', 3); SELECT @@ERROR AS E"); f = r~errors[1]
call check "RAISERROR: number, severity, state, line, words; the batch goes on", r~errors~items = 1 & f~number = 50000 & f~severity = 14 & f~state = 7 & f~line = 2 & f~message == "stock: 3 left" & r~results~items = 2, f~number f~severity f~state f~line f~message r~results~items
r = p~query("RAISERROR('a note', 5, 3)"); f = r~infos[1]; call check "severity 5 is a message, no error", r~ok & r~infos~items = 1 & f~severity = 5 & f~state = 3 & f~message == "a note", r~errors~items r~infos~items
r = p~execute("THROW 50123, 'stop', 2; SELECT 1 AS A"); f = r~errors[1]; call check "THROW inside sp_executesql", \r~ok & f~number = 50123 & f~severity = 16 & f~state = 2 & r~results~items = 0, r~errors~items r~results~items
r = p~query("SELECT COUNT(*) FROM E"); call check "and the line goes on", r~ok & r~value = 2, r~value
say "parameters: TEXT, declared types, a value that was not given (v0.1-dev15, found by lane rexxmas-dotnet)"
one = .array~of(.array~of("@p", "TEXT", "ab"), .array~of("@q", "NTEXT", "gr" || "C3BC"x || "n"), .array~of("@r", "TEXT", .nil), .array~of("@s", "TEXT", ""))
r = p~execute("SELECT @p, @q, @r, @s", one); call check "TEXT and NTEXT", r~ok & r~rows[1][1] == "ab" & r~rows[1][2] == "gr" || "C3BC"x || "n" & r~rows[1][3] == .nil & r~rows[1][4] == "", r~errors~items
r = p~execute("SELECT @t, @s, @b, @f, @d, @i", .array~of(.array~of("@t", "NVARCHAR", "12"), .array~of("@s", "SMALLINT", -3), .array~of("@b", "BIT", 1), .array~of("@f", "FLOAT", 2), .array~of("@d", "DECIMAL", 2.5), .array~of("@i", "INT", .nil)))
got = ""; do col over r~results[1]["columns"]; got = got col~type; end
call check "each comes back as it was declared", got~strip == "NVARCHAR SMALLINT BIT FLOAT DECIMAL INT" & r~rows[1][1] == "12" & r~rows[1][2] = -3 & r~rows[1][6] == .nil, got r~rows[1]~makeString("L", "|")
r = p~execute("SELECT @a", .array~of(.array~of("@a", "NVARCHAR", .TdsClient))); f = r~errors[1]
call check "a parameter with no value: 8178", r~errors~items = 1 & f~number = 8178 & f~message == "The parameterized query '(@a nvarchar(4000))SELECT @a' expects the parameter '@a', which was not supplied.", f~number f~message
r = p~execute("SELECT @a", .array~of(.array~of("@a", "IMAGE", "0102"x))); call check "bytes are refused in words, and the line stays", r~errors~items = 1 & r~errors[1]~number = 50000 & r~errors[1]~message~pos("IMAGE") > 0, r~errors~items
r = p~prepare("SELECT @t", .array~of(.array~of("@t", "NVARCHAR", "007"))); call check "a prepared statement gives the declared type too", r~ok & r~results[1]["columns"][1]~type == "NVARCHAR" & r~rows[1][1] == "007", r~errors~items
r = p~query("SELECT COUNT(*) FROM E"); call check "and the line goes on", r~ok & r~value = 2, r~value
say "MONEY (v0.1-dev16)"
call check "a table", p~query("CREATE TABLE Mny (A MONEY NOT NULL, B MONEY, C SMALLMONEY, D SMALLMONEY NOT NULL)")~ok, ""
call check "its rows", p~query("INSERT INTO Mny VALUES (-922337203685477.5808, 922337203685477.5807, -214748.3648, 0.01), (-0.0001, NULL, NULL, 214748.3647), (70000, 1, 12.5, -1)")~ok, ""
r = p~query("SELECT A, B, C, D FROM Mny"); got = ""; do row over r~rows; do i = 1 to 4; v = row[i]; if v == .nil then v = "NULL"; got = got v; end; end
call check "MONEY goes out and comes in", got~strip == "-922337203685477.5808 922337203685477.5807 -214748.3648 0.0100 -0.0001 NULL NULL 214748.3647 70000.0000 1.0000 12.5000 -1.0000", got
call check "as MONEY, not as DECIMAL", r~results[1]["columns"][2]~type == "MONEY", r~results[1]["columns"][2]~type
p~close
say "names and passwords"
w18 = "Login failed. The login is from an untrusted domain and cannot be used with Integrated authentication."
x = .TdsClient~new("127.0.0.1", port); r = x~login("", "", "", , .true); call check "a Windows login while every name is taken: 18452 (v0.1-dev16)", \r~ok & r~errors[1]~number = 18452 & r~errors[1]~severity = 14 & r~errors[1]~message == w18, r~errors~items; x~close
server~logins = .directory~new~~put("secret", "ann")
x = .TdsClient~new("127.0.0.1", port); r = x~login("ann", "wrong", ""); call check "a wrong password: 18456", \r~ok & r~errors[1]~number = 18456 & r~errors[1]~message == "Login failed for user 'ann'.", r~errors~items; x~close
x = .TdsClient~new("127.0.0.1", port); r = x~login("", "", "", , .true); call check "a Windows login while names are kept: 18452", \r~ok & r~errors[1]~number = 18452, r~errors~items; x~close
x = .TdsClient~new("127.0.0.1", port); r = x~login("bob", "secret", ""); call check "a name that is not known: 18456", \r~ok & r~errors[1]~number = 18456, r~errors~items; x~close
x = .TdsClient~new("127.0.0.1", port); r = x~login("ann", "secret", "Wire"); call check "the right password", r~ok, r~errors~items
r = x~query("SELECT SUSER_SNAME(), @@SPID"); call check "SUSER_SNAME is the name of the login", r~rows[1][1] == "ann" & r~rows[1][2] > 50, r~rows[1]~makeString("L", "|"); x~close
say "a line out of the client's pool (v0.1-dev23)"
p = .TdsClient~new("127.0.0.1", port); r = p~login("ann", "secret", "Wire"); r = p~query("CREATE TABLE #p (A INT); INSERT INTO #p VALUES (4); SELECT A FROM #p"); call check "a temporary table", r~ok & r~value = 4, r~errors~items
r = p~execute("SELECT A + @n FROM #p", .array~of(.array~of("@n", "INT", 1))); call check "  also in sp_executesql", r~ok & r~value = 5, r~errors~items; r = p~query("SET NOCOUNT ON; USE master; BEGIN TRAN"); r = p~query("SELECT @@TRANCOUNT"); call check "an open transaction", r~value = 1, r~value
p~fromPool; r = p~query("SELECT DB_NAME(), @@TRANCOUNT"); call check "RESETCONNECTION: the database of the login, and no transaction", r~ok & r~rows[1][1] == "Wire" & r~rows[1][2] = 0 & r~counts~items = 1, r~rows[1]~makeString("L", "|"); r = p~query("SELECT * FROM #p"); call check "  the temporary table is gone", \r~ok & r~errors[1]~number = 208, r~errors~items
r = p~query("SELECT 1"); call check "  and the line is good", r~value = 1, r~value; p~close
say "a WHILE that does not end, and the client's wish to stop (v0.1-dev24)"
w = .TdsClient~new("127.0.0.1", port); r = w~login("ann", "secret", "Wire"); w~send(1, w~headers || .TdsWire~utf16("DECLARE @i INT = 0; WHILE 1 = 1 SET @i += 1")); call SysSleep 0.5; w~send(6, ""); r = w~reply; r = w~reply
call check "the loop stops", r~ok, r~errors~items; r = w~query("SELECT 5"); call check "  and the line is good", r~ok & r~value = 5, r~errors~items; r = c2~query("SELECT 6"); call check "  and other lines get their turn", r~ok & r~value = 6, r~errors~items; w~close
c2~close
server~stop
call SysSleep 0.3
call tsqlRemoveTree root
say; say .checks "checks," .bad "failed"
exit .bad > 0
check: procedure
  use arg what, good, got
  .local~checks = .checks + 1
  if good then return
  .local~bad = .bad + 1
  say "FAILED" what; say "       got:" got
  return
::class Wrapped
::method init; expose s; use arg s
::method send; expose s; use arg data; return s~send(data)
::method recv; expose s; use arg n; return s~recv(n)
::method close; expose s; return s~close
::requires "TdsServer.cls"
::requires "TdsClient.cls"
