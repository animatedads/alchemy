# Ganger (mssqlshim v0.1-dev12): NoSQLServer as a lookalike of Microsoft SQL Server

**Ganger** is the name of the product, given by Tom Dyer on 31 December 2026: a double, one that is taken for another. The package, its classes and its paths are still called mssqlshim, so that nobody who uses them has to change anything. Ringer (msqlshim) is its sister for MySQL.

Architecture: Tom Dyer ("an ms SQL server lookalike mode for .net apps ... for both .clr and emulated windows", 31 December 2026).
Code and this text: Claude (Fable 5.2), lane mssql-front. NoSQLServer is a package of its own (ChatGPT, Muse, Claude); v0.94-dev19 is used.

**Measured with real .NET clients on v0.1-dev6** (lane rexxmas-dotnet, REQ-00017605, 31 December 2026, .NET runtime 8.0.34 on Linux x64, `tests/witness/trial.cs` as it is in this package): **38 of 39 steps pass with System.Data.SqlClient 4.8.6, and 38 of 39 with Microsoft.Data.SqlClient 5.2.2** (Encrypt=False). v0.1-dev1 gave 21 and 13. The one step that fails is `EXEC sp_who` by CommandType.StoredProcedure: error 2812, which is the right answer of a server without that procedure. Parameters, Prepare (sp_prepexec and sp_execute), SCOPE_IDENTITY as a Decimal, the metadata of every type, a three-part name, arithmetic in a WHERE and the pool all pass. Not run by anyone: Windows, Entity Framework, Dapper, TLS, a real SQL Server beside it.

**New in v0.1-dev12:** ORDER BY goes without case also in a join, with DISTINCT, beside a subquery and beside a calculation; these rows are sorted by Ganger after the engine answers, then OFFSET, FETCH and TOP are applied. Still by the characters: ORDER BY after GROUP BY by something other than the grouped column.

**New in v0.1-dev11:** GROUP BY a text column and DISTINCT take `Ann`, `ann` and `Ann ` for one, as SQL Server does; the spelling answered is one of those stored. Left by the characters: GROUP BY in a join, beside a subquery, or where the column is also used in another way in the list or in HAVING; DISTINCT over a calculation or with OFFSET.

**New in v0.1-dev10: `sp_who`, `sp_tables`, `sp_columns`, `sp_helpdb`,** which tools and drivers call when they connect. `EXEC sp_who` was the one step of 39 that failed with the real .NET clients (measured on v0.1-dev6; not yet run again).

- By `EXEC` (with or without the word) and by name over the wire (`CommandType.StoredProcedure`). Parameters by position or by `@name`. The columns are those of Microsoft's documentation; nothing was compared with a run on a SQL Server.
- `sp_who` gives one row, the caller's own: the server keeps no list of sessions.
- `sp_tables` and `sp_columns` list the tables of the current database, not views. `_`, `%` and `[x]` are wildcards as in LIKE. The sizes and type numbers of `sp_columns` follow ODBC; for DATE, TIME and DATETIME2 the number -9 is from memory of SQL Server's habit. `SS_DATA_TYPE` is NULL.
- `sp_helpdb` gives the databases; `created` is NULL, `owner` is always `sa`, and with a name a second result set describes the folder.
- Any other system procedure is still error 2812.
- `ALTER TABLE ... ADD` is still refused: NoSQLServer v0.94-dev19 cannot add a column. The message now says so; the wish went to lane nosqlserver (REQ-00017709).

**New in v0.1-dev9: IF ... ELSE and BEGIN ... END.** Before, both were refused.

- Blocks may be inside blocks, and `ELSE IF` works. The batch is read whole before any of it runs: a BEGIN without END, or an ELSE without IF, gives error 102 or 156 and nothing is done.
- A condition is one of: `[NOT] EXISTS (SELECT ...)`, `OBJECT_ID(...) IS [NOT] NULL`, `x IS [NOT] NULL`, or one comparison (`=`, `<>`, `<`, `>`, `<=`, `>=`) of variables and values. Two texts are compared without case. A comparison with NULL is not true, and NOT does not make it true.
- **Refused:** AND and OR in a condition, WHILE, TRY ... CATCH. An IF condition that fails ends the batch.
- Different from SQL Server: a variable declared in a branch that is not run does not exist afterwards (SQL Server declares every variable of a batch).

Also mended: `SELECT 'two words'` with no AS gave "Fault inside this server" in every earlier version.

**New in v0.1-dev8: keys and sorting without case**, the two largest differences that were left from SQL Server's usual collation.

1. **PRIMARY KEY and UNIQUE take `Ann` and `ann` for one value.** An INSERT or an UPDATE that would make a second one is refused with error 2627 before anything is written, also two rows of one INSERT, and `'ANN  '` with blanks at the end. A row may change the case of its own key. A NULL in a key column is not looked at.
2. **ORDER BY a text column sorts without case**: ann, Bob, bob, cy, Dee. Before, capitals came first. Numbers sort as numbers, as before.

What this costs and where it stops:
- An INSERT asks the table once for each row and key that has a text column. An UPDATE that sets a column of such a key reads the key columns of the whole table. An UPDATE that sets no key column costs nothing more.
- A table made before v0.1-dev8 has no keys in the catalogue and keeps telling `Ann` from `ann` in its keys. Make it again.
- ORDER BY a text goes without case. The exception: after GROUP BY, ordering by a text other than a folded grouped column is by the characters. In a join, with DISTINCT, beside a subquery or a calculation all rows are fetched and sorted by Ganger, so TOP does not save the engine work there.
- GROUP BY in a join or where the grouped column is used in another way, and DISTINCT over a calculation or with OFFSET, still take `Ann` and `ann` for two.
- Only A to Z are folded, not accented letters. Rows that differ in case only come in no fixed order among themselves unless a second sort column is given.

**New in v0.1-dev7:** `SET LOCK_TIMEOUT n` and `@@LOCK_TIMEOUT`. A session waits n milliseconds for the lock of the one writer and then gets error 1222; 0 is not at all. The trial above showed the one place where a step passes and SQL Server does otherwise: a second connection that reads while the first has a transaction open gets 1222 here after `house~lockSeconds` (5 seconds); SQL Server waits for ever by default, so the client gets its own timeout, error -2. Ganger never waits for ever: -1 means the house's `lockSeconds`. The reason: a statement that waited longer than its client would run after the client had given up. A program that retries on -2 and not on 1222 sees this difference.

**New in v0.1-dev6: what the Steel Cage machines asked for** (lane steel-cage-machines, REQ-00017505 and REQ-00017559, after it built sqlcmd on this package):

1. **The order of what came.** `TdsReply~events` is everything of an answer in the order of the wire: Directories with `kind` (TABLE, COUNT, ERROR, INFO) and `item` (the result, the number, the fault). `results`, `counts`, `errors` and `infos` are as before.
2. **The line of an error.** An error says the line of the batch where its statement begins, as SQL Server does (`Msg 208, Level 16, State 1, Server SQL1, Line 4`). `TSqlFault~line` in process; `line`, `server` and `procedure` in a fault of `TdsReply`. `server~name = "SQL1"` sets the name the server says (MSSQLSHIM until it is set).
3. **SET NOCOUNT ON holds for a SELECT too**: the rows come, the count does not. Before, only INSERT, UPDATE and DELETE lost their count.
4. **A NoSQLServer that is too old says so**: "Ganger needs NoSQLServer v0.94-dev19 or newer; found v0.94-dev18. Put the folder of the newer NoSQLServer before any other on REXX_PATH." Before, every statement gave "Fault inside this server".
5. **No private methods any more**, as the estate's coding rules ask: a subclass can replace `send`, `exact` and `message` of `TdsClient` and call the others.
6. **`TdsClient~new(line)`** takes a line that is open already, any object with `send`, `recv` and `close`, in place of a host and a port.

The line of an error is found by the first words of the statement in the text as it was written; the same words inside a comment before it would give the line of the comment.

**New in v0.1-dev5:** a decimal value has every place of its column or label (`2.500000` under a scale of 6; before, `2.5`), and AVG of a decimal and a quotient of decimals have at least six places, as in SQL Server. Asked for by lane rexxmas-dotnet (REQ-00017569): `System.Decimal` prints its scale. Still different: the precision of a computed value is always 38 in its label; SQL Server works out a smaller one. Nothing else changed from v0.1-dev4, which has its Autobuild PASS.

**New in v0.1-dev4: what a real .NET client needs.** The chat of lane rexxmas-dotnet ran Microsoft's own clients on a real .NET runtime (8.0.34, Linux x64; System.Data.SqlClient 4.8.6 and Microsoft.Data.SqlClient 5.2.2) against v0.1-dev1, with one C# program of 39 steps (REQ-00017501; the program is `tests/witness/trial.cs`, how to build it is `tests/witness/trial_build.txt`). As published 21 and 13 of the 39 steps passed. This version mends what it found:

1. **A command with a parameter** (`SqlCommand` with `Parameters`): the answer to the login now gives the collation (ENVCHANGE 7). Without it the client could send no text parameter at all.
2. **A NOT NULL column** of INT, BIGINT, SMALLINT, TINYINT, BIT, FLOAT or DATETIME goes in SQL Server's fixed type and without a length byte. Before, the client could not read such a column. An IDENTITY column keeps its other flags.
3. **`SqlCommand.Prepare()`**: `sp_prepare`, `sp_prepexec`, `sp_execute` and `sp_unprepare` are there (statements by handle; a handle lives as long as its connection).
4. **`SCOPE_IDENTITY()` and `@@IDENTITY` are NUMERIC(38,0)**, as SQL Server gives them, so `(decimal)cmd.ExecuteScalar()` works.
5. **Another database by its three-part name** in a SELECT: `SELECT COUNT(*) FROM Trial.dbo.Orders` from master. All tables of the statement must be of that one database.
6. **A VARCHAR or CHAR column is a varchar or char over the wire** (one byte for a character, Windows-1252), not an nvarchar.
7. **A variable lives for one batch.** Before, a `DECLARE` of one batch was still known in the next.

**Shown since:** the 39 steps were run on v0.1-dev6 (above): 38 pass with each client.

**New in v0.1-dev3:** the name, in this text, in `SELECT @@VERSION` and in the line the server writes when it starts. Nothing else changed from v0.1-dev2.

Programs written for SQL Server talk to it over SQL Server's own protocol, TDS 7.4, and in SQL Server's own SQL, T-SQL.
It is a lookalike for tests and sealed networks. It is not a product of Microsoft, and `SELECT @@VERSION` says so.

    rexx mssql_server.rex DATABASE_ROOT [PORT [HOST]]         # 1433 and 127.0.0.1 when not given

**New in v0.1-dev2** (with NoSQLServer v0.94-dev19, where both were built for this): `a` and `A` are the same in a comparison, as in SQL Server's usual collation, and `+`, `-`, `*` work in a WHERE (`WHERE Qty * Price > 100`). Both were refusals or differences in v0.1-dev1. A database made by v0.1-dev1 keeps comparing by the characters; make its tables again.

The parts, each usable alone:

| File | What |
| --- | --- |
| `src/TdsServer.cls` | the server: `.TdsServer~new(root, host, port)~serve` |
| `src/TdsClient.cls` | a client in ooRexx: login, SQL, `sp_executesql` with parameters, transactions. For a `sqlcmd` or a `SqlConnection` of an emulated machine |
| `src/TSqlDialect.cls` | T-SQL without a wire: `.TSqlSession~new(house, user, database)~run(text, parameters)` gives the answers as objects. An emulated program in the same process needs no socket |
| `src/TSqlHouse.cls` | the databases of one root, the catalogue, the one transaction |
| `src/TSqlFunctions.cls` | the functions of T-SQL that the engine lacks, given to its function registry |
| `src/TdsWire.cls` | the bytes of TDS: types, texts, packets |

## Which programs can connect

- **A program with no encryption asked for** connects: `System.Data.SqlClient` by default, and any driver with encryption off.
- **`Microsoft.Data.SqlClient` 4.0 and later asks for encryption by default.** There is no TLS here. Write `Encrypt=False` in the connection string, or the line ends at the first step.
- Every name and password is taken, unless `server~logins` is a Directory of name -> password. Then a wrong one is error 18456.
- Checked with a client that is not ours: python-tds 1.17.1 (`tests/witness/witness_pytds.py`, its output beside it). **No .NET program was run against it**: there is no .NET runtime in the place where this was built. That is the next check, and the first thing to do with it.

## What works

- **Databases:** CREATE DATABASE, DROP DATABASE, USE. `master` is always there. Each database is a folder under the root.
- **Tables:** CREATE TABLE with INT, BIGINT, SMALLINT, TINYINT, BIT, DECIMAL/NUMERIC(p,s), MONEY, FLOAT, CHAR, VARCHAR, NCHAR, NVARCHAR (also MAX), TEXT, DATETIME, DATETIME2, DATE, TIME, UNIQUEIDENTIFIER; IDENTITY(seed, step); DEFAULT; NOT NULL; PRIMARY KEY; UNIQUE. DROP TABLE [IF EXISTS], TRUNCATE TABLE. `[names]`, `"names"`, `dbo.`, `database.dbo.`.
- **INSERT:** VALUES with many rows, DEFAULT VALUES, INSERT ... SELECT, OUTPUT INSERTED.column, SET IDENTITY_INSERT. A number of IDENTITY is never given twice, also after a refused row or a restart.
- **SELECT:** TOP n and TOP (n), DISTINCT, joins, WHERE, GROUP BY, HAVING, ORDER BY (a column, a name of the list, a number), OFFSET ... FETCH, UNION and UNION ALL, subqueries with IN and EXISTS, CASE, IIF, a SELECT without FROM, `SELECT @v = column`. The columns of an answer have the names and types that SQL Server gives: as written in CREATE TABLE, or the name after AS, or none for an expression.
- **UPDATE, DELETE** (with or without FROM).
- **Batches:** statements parted by `;` or by a line that begins with a statement word. DECLARE, SET @v, `@@ROWCOUNT`, `@@IDENTITY`, `SCOPE_IDENTITY()`, `@@TRANCOUNT`, `@@VERSION`, `@@SPID`, SET NOCOUNT, PRINT, `IF condition statement [ELSE statement]` and `BEGIN ... END` (the conditions are listed under New in v0.1-dev9), `EXEC sp_executesql`.
- **Functions:** ISNULL, COALESCE, NULLIF, LEN, DATALENGTH, CHARINDEX, REPLACE, SUBSTRING, LEFT, RIGHT, LTRIM, RTRIM, UPPER, LOWER, REVERSE, REPLICATE, SPACE, STUFF, STR, CONCAT, ABS, ROUND, FLOOR, CEILING, POWER, SQRT, SIGN, `%`, `/` (two whole numbers give a whole number), CAST and CONVERT, GETDATE, SYSDATETIME, GETUTCDATE, YEAR, MONTH, DAY, DATEPART, DATEADD, DATEDIFF, EOMONTH, NEWID, DB_NAME, SUSER_SNAME. `a + b` joins two texts and adds two numbers.
- **Catalogue:** INFORMATION_SCHEMA.TABLES, INFORMATION_SCHEMA.COLUMNS, sys.tables, sys.databases.
- **Transactions:** BEGIN TRANSACTION, COMMIT, ROLLBACK, and the transaction requests of a client (what `SqlTransaction` sends). A transaction works in a copy of the database; others see nothing until COMMIT. One session writes at a time: while a transaction is open, every other session waits `house~lockSeconds` (5) and then gets error 1222. A line that is cut takes its open work and its lock with it.
- **Errors** have SQL Server's numbers, classes and words: 102, 105, 137, 207, 208, 245, 515, 544, 911, 1222, 2627, 2628, 2714, 2812, 3701, 3902, 3903, 4060, 8115, 8134, 18456 and others. After a refused row (a duplicate key, a NULL, a text too long) the batch goes on, as in SQL Server; after any other error it ends.
- **Over the wire:** SQL batches, `sp_executesql` with parameters of the types above, several results in one answer, messages of many packets, NVARCHAR(MAX) in pieces, texts in UTF-16 with characters beyond the first plane.

## What differs from SQL Server

- **`a` and `A` are the same** in `=`, `<>`, `<`, `>`, IN, LIKE and joins, as in SQL Server's usual collation (Latin1_General_CI_AS, which the wire also names). From v0.1-dev8 also in PRIMARY KEY and UNIQUE, and in ORDER BY a plain text column of one table. From v0.1-dev11 also in DISTINCT and GROUP BY of a column of one table. **Still by the characters:** UNION. From v0.1-dev12 ORDER BY in a join, beside a subquery or a calculation goes without case too. Only A to Z are folded, not accented letters.
- **Refused with error 50000 and a sentence that says what:** ALTER, MERGE, a statement that begins WITH, FOREIGN KEY and REFERENCES, CHECK, CREATE UNIQUE INDEX, temporary tables, table variables, stored procedures other than sp_executesql, sp_who, sp_tables, sp_columns, sp_helpdb and the prepared statement ones, SELECT INTO, EXCEPT, INTERSECT, ORDER BY after UNION, TOP with PERCENT or WITH TIES, TOP and OUTPUT in UPDATE and DELETE, UPDATE ... FROM, AND or OR in an IF condition, WHILE, TRY ... CATCH, SAVE TRANSACTION, a name with a blank in it, a table of another database. Nothing is passed over in silence.
- CREATE INDEX (not UNIQUE) is taken and changes nothing: an index changes no answer.
- Server cursors (`sp_cursoropen` and the like) are not there: error 2812. Statements by handle are there since v0.1-dev4, tested with this package's own client only until the .NET steps are run again; no ODBC or JDBC driver has been tried.
- No TLS, no Windows login, no MARS, no bulk copy, no VARBINARY, no XML type, no DATETIMEOFFSET columns (a parameter of that type is taken as its date and time).
- A VARCHAR column holds any character (it is kept as UTF-8), but over the wire it is Windows-1252, as in SQL Server: a character outside it arrives as `?`. Use NVARCHAR for such texts. MONEY goes over the wire as a decimal.
- A table of another database can be read (SELECT) by its three-part name; INSERT, UPDATE and DELETE into another database, and one SELECT over tables of two databases, are refused.
- A date that is compared with a text is compared as a text in the form `YYYY-MM-DD HH:MM:SS.fff`. `Made > '2026-12-31'` is right; `Made = '31 Dec 2026'` is not.
- FLOAT is kept as a decimal number, exact, not as a binary one.
- Isolation is one writer and a copy: no session reads while another has a transaction open. A transaction copies its database once; this is made for tests and small databases.
- IDENTITY numbers of a transaction that is rolled back are given again (SQL Server does not give them again).
- A subquery that needs the outer row works where NoSQLServer has it (EXISTS, IN) and not as a value in the select list.

## How it was tested

    sh run_tests.sh        # REXX_PATH: src of this package, of nosqlserver v0.94-dev19 and what that needs

- `tests/test_dialect.rex`: 266 checks of T-SQL without a wire.
- `tests/test_wire.rex`: 80 checks over a real socket with `TdsClient`: every type there and back, NULL in every type, 302 rows over many packets, errors, parameters, transactions seen from a second line, a cut line, names and passwords.
- `tests/witness/witness_pytds.py`: python-tds 1.17.1, a TDS client by a third party, logs in, makes a database and a table, inserts with typed parameters (a text with ë and €, a Decimal, a datetime, a UUID, a float, a date, a number of ten digits, 5000 characters), reads them back as Python's own types, gets five errors with SQL Server's numbers, two results in one answer, and a rollback and a commit through its own transaction calls. Its output is `tests/witness/witness_pytds.out` (of v0.1-dev4: one line differs from dev3, the identity is now a Decimal). It is not run by Autobuild (the build machine need not have python-tds).
- The expected answers are from Microsoft's documentation of T-SQL and of TDS ([MS-TDS]). Nothing was compared with a real SQL Server. Real .NET clients were run against v0.1-dev1 and v0.1-dev6 by lane rexxmas-dotnet (above); later versions were not run with them.
