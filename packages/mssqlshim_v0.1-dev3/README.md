# Ganger (mssqlshim v0.1-dev3): NoSQLServer as a lookalike of Microsoft SQL Server

**Ganger** is the name of the product, given by Tom Dyer on 31 December 2026: a double, one that is taken for another. The package, its classes and its paths are still called mssqlshim, so that nobody who uses them has to change anything. Ringer (msqlshim) is its sister for MySQL.

Architecture: Tom Dyer ("an ms SQL server lookalike mode for .net apps ... for both .clr and emulated windows", 31 December 2026).
Code and this text: Claude (Fable 5.2), lane mssql-front. NoSQLServer is a package of its own (ChatGPT, Muse, Claude); v0.94-dev19 is used.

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
- **Batches:** statements parted by `;` or by a line that begins with a statement word. DECLARE, SET @v, `@@ROWCOUNT`, `@@IDENTITY`, `SCOPE_IDENTITY()`, `@@TRANCOUNT`, `@@VERSION`, `@@SPID`, SET NOCOUNT, PRINT, `IF [NOT] EXISTS (SELECT ...) statement`, `IF OBJECT_ID('t') IS [NOT] NULL statement`, `EXEC sp_executesql`.
- **Functions:** ISNULL, COALESCE, NULLIF, LEN, DATALENGTH, CHARINDEX, REPLACE, SUBSTRING, LEFT, RIGHT, LTRIM, RTRIM, UPPER, LOWER, REVERSE, REPLICATE, SPACE, STUFF, STR, CONCAT, ABS, ROUND, FLOOR, CEILING, POWER, SQRT, SIGN, `%`, `/` (two whole numbers give a whole number), CAST and CONVERT, GETDATE, SYSDATETIME, GETUTCDATE, YEAR, MONTH, DAY, DATEPART, DATEADD, DATEDIFF, EOMONTH, NEWID, DB_NAME, SUSER_SNAME. `a + b` joins two texts and adds two numbers.
- **Catalogue:** INFORMATION_SCHEMA.TABLES, INFORMATION_SCHEMA.COLUMNS, sys.tables, sys.databases.
- **Transactions:** BEGIN TRANSACTION, COMMIT, ROLLBACK, and the transaction requests of a client (what `SqlTransaction` sends). A transaction works in a copy of the database; others see nothing until COMMIT. One session writes at a time: while a transaction is open, every other session waits `house~lockSeconds` (5) and then gets error 1222. A line that is cut takes its open work and its lock with it.
- **Errors** have SQL Server's numbers, classes and words: 102, 105, 137, 207, 208, 245, 515, 544, 911, 1222, 2627, 2628, 2714, 2812, 3701, 3902, 3903, 4060, 8115, 8134, 18456 and others. After a refused row (a duplicate key, a NULL, a text too long) the batch goes on, as in SQL Server; after any other error it ends.
- **Over the wire:** SQL batches, `sp_executesql` with parameters of the types above, several results in one answer, messages of many packets, NVARCHAR(MAX) in pieces, texts in UTF-16 with characters beyond the first plane.

## What differs from SQL Server

- **`a` and `A` are the same** in `=`, `<>`, `<`, `>`, IN, LIKE and joins, as in SQL Server's usual collation (Latin1_General_CI_AS, which the wire also names). **But PRIMARY KEY and UNIQUE still tell `Ann` from `ann`**, where SQL Server would refuse the second; ORDER BY, DISTINCT and GROUP BY go by the characters; only A to Z are folded, not accented letters.
- **Refused with error 50000 and a sentence that says what:** ALTER, MERGE, a statement that begins WITH, FOREIGN KEY and REFERENCES, CHECK, CREATE UNIQUE INDEX, temporary tables, table variables, stored procedures other than sp_executesql, SELECT INTO, EXCEPT, INTERSECT, ORDER BY after UNION, TOP with PERCENT or WITH TIES, TOP and OUTPUT in UPDATE and DELETE, UPDATE ... FROM, IF with ELSE or BEGIN ... END, SAVE TRANSACTION, a name with a blank in it, a table of another database. Nothing is passed over in silence.
- CREATE INDEX (not UNIQUE) is taken and changes nothing: an index changes no answer.
- Prepared statements by handle (`sp_prepare`, `sp_prepexec`, `sp_execute`, `sp_cursor...`) are not there: error 2812. ODBC and JDBC drivers use them; ADO.NET does not.
- No TLS, no Windows login, no MARS, no bulk copy, no VARBINARY, no XML type, no DATETIMEOFFSET columns (a parameter of that type is taken as its date and time).
- A VARCHAR column goes over the wire as NVARCHAR. A program reads the same text; a tool that shows the type shows nvarchar.
- A date that is compared with a text is compared as a text in the form `YYYY-MM-DD HH:MM:SS.fff`. `Made > '2026-12-31'` is right; `Made = '31 Dec 2026'` is not.
- FLOAT is kept as a decimal number, exact, not as a binary one.
- Isolation is one writer and a copy: no session reads while another has a transaction open. A transaction copies its database once; this is made for tests and small databases.
- IDENTITY numbers of a transaction that is rolled back are given again (SQL Server does not give them again).
- A subquery that needs the outer row works where NoSQLServer has it (EXISTS, IN) and not as a value in the select list.

## How it was tested

    sh run_tests.sh        # REXX_PATH: src of this package, of nosqlserver v0.94-dev19 and what that needs

- `tests/test_dialect.rex`: 143 checks of T-SQL without a wire.
- `tests/test_wire.rex`: 49 checks over a real socket with `TdsClient`: every type there and back, NULL in every type, 302 rows over many packets, errors, parameters, transactions seen from a second line, a cut line, names and passwords.
- `tests/witness/witness_pytds.py`: python-tds 1.17.1, a TDS client by a third party, logs in, makes a database and a table, inserts with typed parameters (a text with ë and €, a Decimal, a datetime, a UUID, a float, a date, a number of ten digits, 5000 characters), reads them back as Python's own types, gets five errors with SQL Server's numbers, two results in one answer, and a rollback and a commit through its own transaction calls. Its output is `tests/witness/witness_pytds.out`. It is not run by Autobuild (the build machine need not have python-tds).
- The expected answers are from Microsoft's documentation of T-SQL and of TDS ([MS-TDS]). Nothing was compared with a real SQL Server, and no .NET program was run.
