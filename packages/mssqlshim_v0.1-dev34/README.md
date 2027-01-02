# Ganger (mssqlshim v0.1-dev34): NoSQLServer as a lookalike of Microsoft SQL Server

**Ganger** is the name of the product, given by Tom Dyer on 31 December 2026: a double, one that is taken for another. The package, its classes and its paths are still called mssqlshim, so that nobody who uses them has to change anything. Ringer (msqlshim) is its sister for MySQL.

Architecture: Tom Dyer ("an ms SQL server lookalike mode for .net apps ... for both .clr and emulated windows", 31 December 2026).
Code and this text: Claude (Fable 5.2); v0.1-dev9 to dev13 Claude (Sonnet 5.6); from v0.1-dev14 Claude (Opus 5.6). Lane mssql-front. NoSQLServer is a package of its own (ChatGPT, Muse, Claude); v0.94-dev20 is used.

**Measured with real .NET clients on v0.1-dev6** (lane rexxmas-dotnet, REQ-00017605, 31 December 2026, .NET runtime 8.0.34 on Linux x64, `tests/witness/trial.cs` as it is in this package): **38 of 39 steps pass with System.Data.SqlClient 4.8.6, and 38 of 39 with Microsoft.Data.SqlClient 5.2.2** (Encrypt=False). v0.1-dev1 gave 21 and 13. The one step that fails is `EXEC sp_who` by CommandType.StoredProcedure: error 2812, which is the right answer of a server without that procedure. Parameters, Prepare (sp_prepexec and sp_execute), SCOPE_IDENTITY as a Decimal, the metadata of every type, a three-part name, arithmetic in a WHERE and the pool all pass. Not run by anyone: Windows, Entity Framework, Dapper, TLS, a real SQL Server beside it.

**New in v0.1-dev34: on NoSQLServer v0.94-dev22, which reads a whole query as a tree.**

- This version names nosqlserver v0.94-dev22 (Claude (Opus 5.6), on Tom Dyer's word of 2 January 2027). The faults that Ganger went around since v0.1-dev18 are mended there,
  and a related subquery takes seconds where it took minutes. What this package does around them is still there and does no harm.
- `MAX(x.Pay - o.Pay)` in a subquery has the digits behind the point that its columns have: 20.00, and not 20 (the type said a scale of 0).

Nothing else is changed in the code of this package. Not run with a real .NET client.

**New in v0.1-dev33: a table read twice, `@p IS NULL OR ...`, `~`, and the limits of INT and BIGINT.**

Repaired, each wrong without an error in every version before:

- **A subquery that reads the table of the outer query under another name, while the table outside keeps its plain name:**
  `SELECT E.Id, (SELECT MAX(x.Pay - E.Pay) FROM E x) FROM E`. The engine took `E.Pay` from the row of `x`, so the difference was always 0. The same in
  UPDATE and DELETE, and with an alias that is the name of a table inside. One test of v0.1-dev29 had the wrong answer written down as the right one; it is corrected.
- **SUM or AVG over a name from outside in a condition:** `WHERE o.N < (SELECT SUM(x.N * o.K) FROM A x)` found no row.
- **`N + 1` beyond 2147483647 went on as a BIGINT,** and `B + 1` beyond 9223372036854775807 went out under the type BIGINT. Both are error 8115 now, where every
  part is known to be a whole number of that size; in a condition or inside a function the calculation still goes on.

The first two are faults of NoSQLServer, which is not changed here. They were looked for with a generator of its own, compared with SQLite: six seeds, 445 statements,
no difference.

New:

- **`WHERE @p IS NULL OR N = @p`** was refused (error 102), with a value as with NULL; so were `5 IS NOT NULL`, `N + 5 IS NULL` without brackets and `-N IS NULL`.
- **`~N`**, and of a BIT the other value (it goes out as INT).

Not there: a LEFT JOIN of a DATE with a DATETIME is refused. Not run with a real .NET client.

**New in v0.1-dev32: texts go without case in every condition; TOP with PERCENT and WITH TIES.**

Repaired, each wrong without an error in every version before:

- **`V BETWEEN 'A' AND 'B'` did not find `b`,** in a column as in a calculation. =, <, > and IN with a column were right.
- **IN with something worked out on its left** (`SUBSTRING(V, 1, 1) IN ('A', 'c')`, also with a subquery), **`CASE V WHEN 'B' THEN ...`** and **`NULLIF(V, 'B')`** in a select list went by upper and lower case and by blanks at the end.
- **A date in a BETWEEN within parentheses** was still compared by its characters in v0.1-dev30 and v0.1-dev31.

New: `TOP n PERCENT`, `TOP n WITH TIES` and both together, in a query and in a table in parentheses; errors 1031 and 1062. In UPDATE and DELETE PERCENT is refused.

The measure is Microsoft's documentation; no real SQL Server was asked, and no .NET client has been run on this version. 1,059 random statements were put to it and to SQLite: 1,058 gave the same, none was refused. One differs, and SQLite is the one that is off: it divides a CASE of a DECIMAL and an INT by the type of the single value.

**New in v0.1-dev31: equal texts are one group everywhere, and INT has its limits in UPDATE.**

Repaired, each wrong without an error in every version before:

- **'ab', 'AB' and 'ab ' were two or three groups** in COUNT(DISTINCT V), in GROUP BY V when V also stood in a sum or the query was a join, in GROUP BY and DISTINCT of `V + 'x'`, and with a subquery in WHERE. SQL Server's usual collation takes them for one. A plain GROUP BY V and DISTINCT V were right since v0.1-dev11.
- **`UPDATE L SET N = N + 1` went beyond 2147483647 in an INT,** and beyond 32767 in a SMALLINT; it is error 8115. In a SELECT such a sum still goes on as a BIGINT, where SQL Server gives the error.
- Refused: DISTINCT over a text that is worked out, together with OFFSET.

The measure is Microsoft's documentation; no real SQL Server was asked, and no .NET client has been run on this version. 1,362 random statements, now also over texts that differ in case and in blanks at the end, were put to it and to SQLite: all gave the same, none was refused.

**New in v0.1-dev30: dates are compared as dates, and values that change their type.**

Repaired, each wrong without an error in every version before:

- **A date in a comparison was compared by its characters.** `WHERE T = '2026-05-06'` with a DATETIME found nothing, `T BETWEEN '2026-05-06' AND '2026-05-07'` left out midnight of the last day, and `T > '05/06/2026'` meant nothing. Now a text beside a date gets the form of its type, in =, <>, <, >, IN, BETWEEN, joins, CASE, HAVING and IF; a text that is no date is error 241. Two dates of different types, a DATE beside a DATETIME, are compared as moments.
- **A DECIMAL cut what did not fit;** 1.25 in a DECIMAL(5,1) is 1.3 now.
- **ISNULL has the type of its first value:** ISNULL of a VARCHAR(3) cuts the other value to three characters, and of an INT makes 2 of 2.5. COALESCE does not do so.
- **`CAST('1.5' AS INT)` gave 1;** it is error 245, also in INSERT. An empty text is 0. `CAST(12345 AS VARCHAR(3))` is `*`, and error 8115 for NVARCHAR.
- **`C LIKE 'x'` with a CHAR(5)** found nothing, for the blanks at its end. They still count with NCHAR and NVARCHAR, as in SQL Server.
- **v0.1-dev29 only, now and then:** `GETDATE() - 1`, and GETDATE() in CONVERT with a style, could fail or give the text unchanged, when the clock went on by a millisecond in between.

New: COUNT_BIG without OVER. (A sum of INT values beyond 2147483647 went on as a BIGINT until v0.1-dev32.) A join of DATE with DATETIME by LEFT JOIN is refused.

The measure is Microsoft's documentation; no real SQL Server was asked, and no .NET client has been run on this version. 1,273 random statements were put to it and to SQLite: all gave the same, none was refused. Dates are not among them; they have checks of their own.

**New in v0.1-dev29: silent wrong answers with FLOAT and DECIMAL repaired, and some forty functions.**

Repaired, each wrong without an error in every version before:

- **A FLOAT, DECIMAL or MONEY with a whole value was divided as a whole number:** `CAST(7 AS FLOAT) / 2`, a FLOAT column with 7 in it and a variable of type FLOAT gave 3, not 3.5. The type decides now, not the look of the value.
- **AVG of an INT column kept its fraction;** in T-SQL it is a whole number.
- **`6 * 7 % 4` was worked out as `6 * (7 % 4)`.** A remainder beside a call or parentheses was refused and works.
- **A FLOAT went out with 9 digits;** now with all it has.
- **Letters outside ASCII were counted as bytes:** LEN(N'é') was 2, and LEFT, RIGHT, SUBSTRING, REVERSE and STUFF could cut a letter in two. UPPER and LOWER left them as they were.
- **1, 1.0 and 1.00 in a FLOAT, or in what is worked out with decimals, were three groups** for GROUP BY, DISTINCT, COUNT(DISTINCT ...), PARTITION BY, and UNION, EXCEPT and INTERSECT of a DECIMAL and an INT.
- **DATETIME + 1 and GETDATE() - 1 gave the same moment or an error;** they count days. DATETIME as text is `May  6 2026  7:08AM`, and the style of CONVERT (101, 103, 112, 126 and others) is obeyed; it was left out. DATE and DATETIME2 take no number (error 206), as in SQL Server.
- DATALENGTH gives bytes (two for a character of NVARCHAR, the size of the type for a number or a date); REPLACE goes without case; SUBSTRING beyond the end adds no blanks; POWER of a whole number is a whole number; ROUND keeps the places of its value (10.567 to one place is 10.600).

New:

- **Functions:** ACOS, ASIN, ATAN, ATN2, CHOOSE, COS, COT, DATETIMEFROMPARTS, DEGREES, DIFFERENCE, EOMONTH with months, EXP, FORMAT (numbers and dates, en-US), GREATEST, ISDATE, LEAST, LOG, LOG10, PARSENAME, PATINDEX, PI, POWER with a fraction, QUOTENAME, RADIANS, SIN, SOUNDEX, SQUARE, STRING_ESCAPE, TAN, TIMEFROMPARTS, TRANSLATE, TRY_CAST, TRY_CONVERT, UNICODE; DATEPART with week and iso_week; the operators `&`, `|` and `^`.
- **An INT column beside a DECIMAL or FLOAT column** in a comparison (`N > D`) was refused (error 245) and works.
- **Types on the wire:** what is worked out with a FLOAT goes out as FLOAT and with a DECIMAL as DECIMAL, also when every value is whole or no row comes back; before, GetDouble and GetDecimal of a client could meet an INT.
- **Errors:** 195 for a function that is not there, 174 for a wrong number of arguments, 207 with the name of the column and not the whole expression.
- Refused: DISTINCT over decimals that are worked out together with OFFSET, FORMAT with another culture than en-US, the operator `~`.

The measure is Microsoft's documentation; no real SQL Server was asked, and no .NET client has been run on this version; python-tds, a client by a third party, reads the same as before (`tests/witness`) and the new types. 2,974 random statements, now with these functions and with DECIMAL and FLOAT columns, were put to it and to SQLite: all gave the same, none was refused.

**New in v0.1-dev28: window functions, CROSS APPLY and OUTER APPLY.**

- **Window functions:** ROW_NUMBER, RANK, DENSE_RANK, NTILE, LAG, LEAD, FIRST_VALUE, LAST_VALUE, SUM, COUNT, COUNT_BIG, AVG, MIN, MAX with PARTITION BY, ORDER BY and frames of ROWS and RANGE; within an expression, in ORDER BY, over a join, with TOP, and `ORDER BY (SELECT NULL)`. Errors 4112, 8117, 10756, 10759. Before, the engine had a few of them, over one table. Refused: a window beside GROUP BY in one query; put the one with GROUP BY in parentheses behind FROM.
- **CROSS APPLY and OUTER APPLY** with a query or VALUES in parentheses, several in a row, and one that reads the one before. Refused: a function behind APPLY, and a JOIN behind it.
- **Mended: `ORDER BY N, Id`** was refused when one of several terms was not in the list, and so was a term that is worked out (`ORDER BY N + Id`).
- **Mended: `WHERE Id = 1.0`** and `Id > 1.5` beside an INT column were refused with the misleading error 245.
- **Mended:** error 207 for a misspelt column behind WHERE named another column. A subquery in the list beside a sum, `SELECT (SELECT MAX(K) FROM B), COUNT(*) FROM A`, was refused.
- Of 1,156 random statements, now also with windows, divisions and grouped expressions, all were answered as SQLite does; none was refused. APPLY is not in SQLite and was compared by hand only.

**New in v0.1-dev27: subqueries that need the row around them, and a misspelt column is no NULL any more.**

- **Mended, wrong without an error in every version before:** `SELECT SUM(Totl) FROM Orders GROUP BY Id` gave NULL for a column that does not exist, and `SELECT Id, Totl ... GROUP BY Id` gave the text TOTL. NoSQLServer up to v0.94-dev21 does so. Now the names in the sums, the terms of GROUP BY and the bare names of the list are looked at before: error 207.
- **Mended: `object_id`** in sys.tables and sys.views was a running number that changed when another table came or went. Now the name alone decides it. It is our number, not SQL Server's.
- **A subquery that needs the row around it** works as one value, with EXISTS, IN, ANY, SOME and ALL, in the list, WHERE, HAVING and ORDER BY, over a join, and in UPDATE, DELETE and their form with FROM: `WHERE N < (SELECT SUM(K) FROM B WHERE B.Id = A.Id)`. Before, the engine had only some forms. What it can do it still does; for the rest the subquery is asked once for each different set of values from the outer rows. Errors 512 and 116.
- **A CASE in the condition of a CASE.**
- **sys.columns, sys.objects, sys.schemas, sys.types**, and OBJECT_ID('dbo.T') as a value. Only the columns that are in the table of the view here; written after Microsoft's pages, not compared with a SQL Server.
- Of 1,142 random statements, now also with these subqueries, 1,141 were answered, all as SQLite does. Refused: 1, for such a CASE in a sum under HAVING NOT. ANY, SOME and ALL are not in SQLite and were compared by hand only.

**New in v0.1-dev26: subqueries that are worked out first.**

- **A subquery with a sum of something worked out** (`SELECT MAX(N * 2) - 5 FROM T`), **with UNION, EXCEPT or INTERSECT, with HAVING or STRING_AGG, or with CASE in its WHERE** is answered, in SELECT, UPDATE and DELETE, behind IN, EXISTS, a comparison or in the select list. Before, it was refused, a sum of an expression with the misleading error 8120. Ganger works it out first and keeps its answer as a table ZQT... while the statement runs.
- This is only possible when the subquery needs nothing of the query around it. One that names a column of the outer query and has one of these forms is still refused.
- **SELECT without FROM but with WHERE**: `SELECT 1 WHERE EXISTS (...)`.
- **Mended:** inside of a transaction the names of such kept tables could stay in `sys.tables` after the statement.
- Of 1,993 random statements, now also with these subqueries, 1,986 were answered, all as SQLite does. Refused: 7.

**New in v0.1-dev25: ALTER TABLE, MERGE, views, VALUES as a table.**

- **ALTER TABLE**: ADD columns (NULL, DEFAULT, WITH VALUES, IDENTITY), ADD PRIMARY KEY, UNIQUE and DEFAULT ... FOR, DROP COLUMN, ALTER COLUMN. NoSQLServer cannot change a table, so a new one is made with the rows of the old one; all of it or nothing. Errors 1779, 2705, 4901, 4922, 4923, 4924, 8111. Refused: DROP CONSTRAINT (names of constraints are not kept), CHECK, FOREIGN KEY, ALTER COLUMN of a key or an IDENTITY.
- **MERGE** with every WHEN, AND conditions, DEFAULT and OUTPUT with `$action`, among them the form that Entity Framework Core writes for an INSERT of several rows. Error 8672 when one row would be changed twice. A target without a key is written anew. Microsoft's description was the measure; it was not compared with a SQL Server, and Entity Framework itself was not run.
- **CREATE VIEW, ALTER VIEW, CREATE OR ALTER VIEW, DROP VIEW**, a view of a view, sys.views and INFORMATION_SCHEMA.VIEWS. A view is asked anew by every statement that reads it. Refused: a change through a view, WITH inside of one.
- `FROM (VALUES (1, 'a'), (2, 'b')) AS V (N, T)`.
- **Mended: `SET N = CASE WHEN M IN (1, 2) ...`**, also with BETWEEN and LIKE, was refused with the misleading error 245. And after a refused row inside of SELECT ... INTO, WITH or OUTPUT INTO the counts of later statements stayed away, as if SET NOCOUNT were ON (v0.1-dev22 to dev24).
- Of 2,270 random statements, now also with views, 2,259 were answered, all as SQLite does. Refused: 11.

**New in v0.1-dev24: WHILE, whole conditions, OUTPUT and TOP in UPDATE and DELETE.**

- **WHILE, BREAK, CONTINUE**, one in the other. Errors 135 and 136 outside of a loop. Before each round the server looks whether the client wants it to stop (its timeout, `SqlCommand.Cancel`) or is gone; then the batch ends. All other lines wait while a loop runs, since one session works at a time.
- **A condition of IF and WHILE** takes AND, OR, NOT, parentheses, BETWEEN, IN with values or a SELECT, and LIKE. NULL is unknown, as in SQL Server: `IF @x = 1 OR NOT (@x = 1)` is not true when @x is NULL.
- **OUTPUT in UPDATE and DELETE**: INSERTED, DELETED, `.*`, expressions and constants (`OUTPUT 1`, which newer versions of Entity Framework write), and OUTPUT ... INTO a table. In INSERT also for a table without IDENTITY.
- **UPDATE TOP (n) and DELETE TOP (n)**, CASE in their WHERE. These go row by row: by the key of the table, or, when it has none, by writing the whole table anew. So they are slow for a large table.
- `SET @i += 1` and `SET N += 1`, also with `-=`, `*=`, `/=`, `%=`.
- COALESCE, ISNULL and NULLIF in the condition of a CASE.
- Of 2,251 random statements, now also with OUTPUT, 2,241 were answered, all as SQLite does. Refused: 10, for a CASE inside of a condition of a CASE or in a subquery.

**New in v0.1-dev23: temporary tables, table variables, SELECT ... INTO, STRING_AGG, and a wrong answer mended.**

- **`FROM A x, A y WHERE x.Id = y.Id`, one table twice behind a comma, ignored its WHERE, without an error, in every version before.** With JOIN or CROSS JOIN it was right. The cause is in NoSQLServer; this package writes a JOIN for it now.
- **`CREATE TABLE #T`**, `tempdb..#T`, `SELECT ... INTO #T`, DROP TABLE [IF EXISTS] #T and `OBJECT_ID('tempdb..#T')`. Each connection has its own. It goes when the connection closes, when a client takes the connection out of its pool again (next line), or at the end of the sp_executesql call that made it; so a command with parameters cannot leave one behind, as in SQL Server. It lives in the database where it was made: after USE another, a SELECT of it alone works and the rest is refused. `##T` is refused.
- **RESETCONNECTION**: when a .NET program opens a connection that its pool gives back, the server makes it as new: open work is rolled back, temporary tables and prepared statements go, SET options and the database are those of the login. Before, all of that stayed from the last user of the connection. Tried with this package's own client only.
- **`DECLARE @T TABLE (...)`**: for one batch; a ROLLBACK leaves its rows alone, as in SQL Server. Error 1087 when it is not declared, 134 when it is twice.
- **`SELECT ... INTO Name`** makes a table with the names and types of the answer; every column can be NULL and none is IDENTITY, where SQL Server takes both from the source. Errors 1038, 2705, 2714.
- **STRING_AGG(x, ',')**, with WITHIN GROUP (ORDER BY ...).
- EXISTS and NOT EXISTS beside AND and OR, when the subquery has one comparison with the outer table. CASE over a join whose tables have columns of the same name, also in its WHERE; before, error 207.
- **Mended: WITH or a table in parentheses of more than 200 rows failed in v0.1-dev22** (error 50000, no wrong answer).
- Of 2,204 random queries, now also with temporary tables, STRING_AGG, commas and compound EXISTS, 2,186 were answered, all as SQLite does. Refused: 18.

**New in v0.1-dev22: WITH, tables in parentheses, CASE in WHERE, UPDATE and DELETE with a join.**

- **WITH** before SELECT, INSERT, UPDATE and DELETE: one query or several, names of columns, and a query that reads itself (100 rounds at most, then error 530; OPTION (MAXRECURSION) is not there). A change of the query of WITH itself is refused.
- **`FROM (SELECT ...) Q`** with a join behind it, TOP in it, `*` over it, arithmetic in the WHERE over it, `Q (a, b)`. Errors 8155, 8156, 8158 and 8159 for its names.
- Both are kept as tables of the database while the statement runs, named ZQT and a number, and dropped at its end, also after an error. So such a SELECT writes files.
- **CASE in the WHERE** of a SELECT over one table. Refused still: in a subquery, in UPDATE and DELETE (over a join from v0.1-dev23).
- **`UPDATE a SET ... FROM A a JOIN B b ON ...`** and DELETE, when the changed table has a PRIMARY KEY, UNIQUE or an IDENTITY. When several rows of the join meet one row, the first is taken; SQL Server does not say which. Outside of a transaction all of it is done or nothing; inside of one, what was done before a fault stays until the ROLLBACK.
- Of 2,989 random queries, now also with WITH and tables in parentheses, 2,913 were answered, all as SQLite does. Refused: 76.

**New in v0.1-dev21: groups worked out here, and a wrong answer mended.**

- **`SUM(N) + Id` in a subquery or in a table in parentheses gave NULL**, without an error, in every version before. In the query itself it is right since v0.1-dev18.
- When NoSQLServer cannot do a query with sums, this package asks it for the rows and makes the groups itself: MIN, MAX, COUNT and AVG of something worked out (`MAX(N * 2)`), any condition in HAVING (`SUM(N) / 2 = 3`, `SUM(N) + Id = 8 OR Id = 2`), DISTINCT over a worked out sum. Every row is read for it, so it is slower than a plain sum. A column that is not grouped is error 8120.
- Of 2,985 random queries 2,864 were answered, all as SQLite does; 4 of 100 are refused (v0.1-dev20: 20 of 100), nearly all for CASE in WHERE, or EXISTS beside AND or OR.

**New in v0.1-dev20: wrong answers mended, and more of T-SQL.** Before the release 2,373 answers to random queries (SELECT, GROUP BY, HAVING, subqueries, UNION and its sisters, ORDER BY, TOP, OFFSET, UPDATE, DELETE) were compared with SQLite: none was different. SQLite is no SQL Server; where the two differ on purpose, Microsoft's description is the measure.

- **Wrong without an error in every version before:** `DATEADD(second, ...)` and `DATEDIFF(second, ...)` were rounded to some hundred seconds; `a UNION ALL b UNION c` kept the doubles of a; in `FROM T a JOIN T2 T` and the like, a table that has an alias was still found under its own name. DATETIME cut its fraction; it is kept in parts of 1/300 second now (.345 is .347), and SMALLDATETIME in whole minutes.
- EXCEPT, INTERSECT, and ORDER BY with OFFSET and FETCH after UNION. CROSS JOIN. ISNULL, COALESCE and NULLIF in WHERE and ON, and `f(x) IS NULL` there.
- `UPDATE [a] SET ... FROM [T] AS [a] WHERE ...` and `DELETE FROM [a] FROM [T] AS [a] WHERE ...` of one table. With a second table or a subquery they are refused.
- DATENAME, DATEFROMPARTS, CONCAT_WS, TRIM; milliseconds in DATEADD and DATEDIFF.

**New in v0.1-dev19: do not use v0.1-dev18.** There, a sum over the very column of GROUP BY was worked out from one row of the group: `SELECT Id, COUNT(Id) ... GROUP BY Id` gave 1 for every group, and `SUM(Id)` gave Id. It was made in v0.1-dev18 by this lane, and found here three quarters of an hour after its release, by 1,650 random queries that were also given to SQLite. v0.1-dev17 does not have this fault, but it has those named below. The same queries found `M + N * CASE ... END`, which was worked out as `(M + N) * CASE`, in v0.1-dev17 and v0.1-dev18.

**New in v0.1-dev18: wrong results in grouped queries mended, and the parts of a date as T-SQL writes them.** Every fault here was found by this lane's own trials.

- **Answers that were wrong, without an error, in every version before:** `HAVING Id = 1` (a column without a sum) gave no row, also in a subquery; `SUM(N) + Id` with GROUP BY Id gave NULL; `CASE Id WHEN 1 THEN ... END` with GROUP BY Id gave its own text back; `DATEDIFF(hour, '10:59', '11:01')` gave 0 and gives 1; `CONCAT(NULL, 'x')` gave NULL and gives `x`. The causes of the first three are in NoSQLServer and are still there; this package asks it in another way.
- **`DATEADD(day, 1, D)`, `DATEDIFF(month, a, b)` and `DATEPART(hour, d)` are taken with the part as a bare word**, which is the only way T-SQL has. Before, they were error 207 and only the part in quotes was taken; that is still taken. A DATE stays a DATE in DATEADD; hours added to a DATE are error 9810.
- `GROUP BY YEAR(D)` with `YEAR(D)` in the list, in HAVING and in ORDER BY; ORDER BY a grouped column or a sum that is not in the list, or one worked out (`ORDER BY SUM(N) * 2 + 1 DESC`), with TOP and OFFSET; `CAST(SUM(N) AS FLOAT)`, CASE and other functions around a sum, `SUM(N) IS NULL` in CASE. All were refused.
- Arithmetic on sums in HAVING (`HAVING SUM(C) * 2 + 1 = 7`) works with NoSQLServer v0.94-dev20, and is refused with an older one. Still refused there: a column beside a sum in one condition, a division of whole numbers, and arithmetic beside a subquery.
- A column that is not grouped is error 8121 in HAVING and 8127 in ORDER BY. A DATE or DATETIME column takes a value that is worked out (`VALUES (DATEADD(day, 1, '2026-01-01'))` was error 2628).

**New in v0.1-dev17: wrong results of arithmetic mended. Do not use an older version where sums matter.**

- **The order of arithmetic was wrong in a SELECT list, in the SET of an UPDATE and in INSERT ... VALUES**, in every version before: `2 * 3 + 1` gave 8, `10 - 3 - 1` gave 8, and an UPDATE stored it. The cause is in NoSQLServer v0.94-dev19, which works such a sum out from the right and without `*` before `+`; WHERE is right there. This package now writes the order out in parentheses, and works `SUM(a) * 2 + 1` out itself. NoSQLServer itself is unchanged.
- **`+` goes by the types of its sides**, not by the look of the values (found by lane rexxmas-dotnet, REQ-00018345). Two text columns with `12` gave 24; now `1212`. `'12' + 1` gave 121; now 13. `'ab' + 1` is error 245.
- Arithmetic beside a sum in HAVING is refused; before, no row came and no word. DISTINCT and ORDER BY on a sum with more than one sign are refused too.
- For classes that extend this package: lane virtual-ad's session overrides `perform`, `statements`, `ground`, `selectIn`, `hideSystem` and `procedure` of TSqlSession, and `login` of the connection. Names and arguments of these are kept; a change would be said here. Every way into another database goes through `selectIn`.

**New in v0.1-dev16: faults mended.**

- **A Windows login was let in as `sa`** (`Integrated Security=SSPI`, `Trusted_Connection=yes`), whatever `server~logins` said about nobody: the flag was not looked at. Now it is error 18452, as in a SQL Server that is in no domain (lane steel-cage-machines, REQ-00018265). A subclass that checks the token itself, as lane virtual-ad's does, calls `login` with the name put into the message and is not touched.
- **A rights check of a subclass did not see the condition of an IF** (v0.1-dev9 to dev15): a class that overrides `perform` to refuse a table, as lane virtual-ad's does, was passed by with `IF EXISTS (SELECT * FROM Pay)`. The condition goes through `perform` now, as the statement `IF ...`.
- MONEY and SMALLMONEY go out as what they are; before, as DECIMAL (lane rexxmas-dotnet, REQ-00018245).
- CREATE PROCEDURE, VIEW, FUNCTION, TRIGGER and their like are refused with error 50000 and a sentence; before, error 102 as if the words were wrong.

**New in v0.1-dev15: the type of an answer is the declared one, and three faults of parameters mended.** Found by lane rexxmas-dotnet with the real System.Data.SqlClient (REQ-00018197).

- **An NVARCHAR parameter with the value `12` came back as INT**, a SMALLINT, BIT or FLOAT as INT or DECIMAL: the type was read off the value. Now it is the declared type, for parameters, variables, texts in quotes, CAST and CONVERT, `a + b` of texts, MIN, MAX, ISNULL, NULLIF, and the functions that always give a text or a whole number. It is right also when no row comes.
- **A parameter of SqlDbType.Text or NText ended the connection.** Both are taken now.
- **A parameter without a value** (in .NET: Value never set) was taken as NULL; it is error 8178 now, as in SQL Server.
- A parameter this server cannot take (VARBINARY, IMAGE, SQL_VARIANT, a table) is refused with error 50000 and the connection stays. Before, the bytes of a VARBINARY went into the statement as they were, and the others ended the connection.
- **A variable holds what its type can hold**: `'abc'` in a VARCHAR(2) is `ab`, 1.005 in a DECIMAL(5,2) is 1.01, `'x'` in an INT is error 245. Before, any value was kept. VARCHAR without a length is one character, as in SQL Server.
- Until v0.1-dev28 the types of arithmetic, SUM, AVG, CASE and COALESCE were read off the values. REAL comes back as FLOAT, SMALLDATETIME as DATETIME.
- For a program that calls `TSqlSession~run` itself: give a parameter its type with `p = .TSqlTyped~new(value)` and `p~declare("nvarchar(20)")`.

**New in v0.1-dev14: RAISERROR, THROW and a true @@ERROR.** Asked for by lane rexxmas-dotnet (REQ-00018021); both statements gave error 102 before.

- `RAISERROR (message, severity, state [, argument ...]) [WITH LOG | NOWAIT | SETERROR]`. The message is a text or a variable, with `%d %i %u %o %x %X %s %%`, flags, width, precision, `*` and `I64`. Severity 11 to 19 is an error (19 needs WITH LOG), 0 to 10 a message (what `SqlConnection.InfoMessage` shows). The batch goes on after it. The options LOG and NOWAIT change nothing.
- `THROW number, message, state`: severity 16, and the batch ends, also when it stands inside sp_executesql.
- `@@ERROR` is the number of the last statement's error, 0 after one that went well. **Before, it was always 0**, so `IF @@ERROR <> 0 ROLLBACK` never rolled back.
- Refused: a severity above 19 (it would close the connection). A number instead of a message is error 18054, as there is no sp_addmessage. THROW alone is error 10704, as there is no TRY ... CATCH.
- Different from SQL Server: SET XACT_ABORT ON changes nothing, so an open transaction stays open after THROW. SQL Server wants a `;` before THROW; here it may be missing. Compared with Microsoft's description, not with a run on a SQL Server.

**New in v0.1-dev12:** ORDER BY goes without case also in a join, with DISTINCT, beside a subquery and beside a calculation; these rows are sorted by Ganger after the engine answers, then OFFSET, FETCH and TOP are applied. Still by the characters: ORDER BY after GROUP BY by something other than the grouped column.

**New in v0.1-dev11:** GROUP BY a text column and DISTINCT take `Ann`, `ann` and `Ann ` for one, as SQL Server does; the spelling answered is one of those stored. Left by the characters: GROUP BY in a join, beside a subquery, or where the column is also used in another way in the list or in HAVING; DISTINCT over a calculation or with OFFSET.

**New in v0.1-dev10: `sp_who`, `sp_tables`, `sp_columns`, `sp_helpdb`,** which tools and drivers call when they connect. `EXEC sp_who` was the one step of 39 that failed with the real .NET clients (measured on v0.1-dev6; not yet run again).

- By `EXEC` (with or without the word) and by name over the wire (`CommandType.StoredProcedure`). Parameters by position or by `@name`. The columns are those of Microsoft's documentation; nothing was compared with a run on a SQL Server.
- `sp_who` gives one row, the caller's own: the server keeps no list of sessions.
- `sp_tables` and `sp_columns` list the tables of the current database, not views. `_`, `%` and `[x]` are wildcards as in LIKE. The sizes and type numbers of `sp_columns` follow ODBC; for DATE, TIME and DATETIME2 the number -9 is from memory of SQL Server's habit. `SS_DATA_TYPE` is NULL.
- `sp_helpdb` gives the databases; `created` is NULL, `owner` is always `sa`, and with a name a second result set describes the folder.
- Any other system procedure is still error 2812.
- (Until v0.1-dev24.) `ALTER TABLE ... ADD` is still refused: NoSQLServer (also v0.94-dev20) cannot add a column. The message now says so; the wish went to lane nosqlserver (REQ-00017709).

**New in v0.1-dev9: IF ... ELSE and BEGIN ... END.** Before, both were refused.

- Blocks may be inside blocks, and `ELSE IF` works. The batch is read whole before any of it runs: a BEGIN without END, or an ELSE without IF, gives error 102 or 156 and nothing is done.
- A condition is one of: `[NOT] EXISTS (SELECT ...)`, `OBJECT_ID(...) IS [NOT] NULL`, `x IS [NOT] NULL`, or one comparison (`=`, `<>`, `<`, `>`, `<=`, `>=`) of variables and values. Two texts are compared without case. A comparison with NULL is not true, and NOT does not make it true.
- **Refused:** TRY ... CATCH (AND, OR and WHILE are there from v0.1-dev24). An IF condition that fails ends the batch.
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

Older "New in" notes (v0.1-dev2 to v0.1-dev7) are in [CHANGES.md](CHANGES.md).

## Which programs can connect

- **A program with no encryption asked for** connects: `System.Data.SqlClient` by default, and any driver with encryption off.
- **`Microsoft.Data.SqlClient` 4.0 and later asks for encryption by default.** There is no TLS here. Write `Encrypt=False` in the connection string, or the line ends at the first step.
- A Windows login is refused (18452). Otherwise every name and password is taken, unless `server~logins` is a Directory of name -> password. Then a wrong one is error 18456.
- Checked with a client that is not ours: python-tds 1.17.1 (`tests/witness/witness_pytds.py`, its output beside it). **No .NET program was run against it**: there is no .NET runtime in the place where this was built. That is the next check, and the first thing to do with it.

## What works

- **Databases:** CREATE DATABASE, DROP DATABASE, USE. `master` is always there. Each database is a folder under the root.
- **Tables:** CREATE TABLE with INT, BIGINT, SMALLINT, TINYINT, BIT, DECIMAL/NUMERIC(p,s), MONEY, FLOAT, CHAR, VARCHAR, NCHAR, NVARCHAR (also MAX), TEXT, DATETIME, DATETIME2, DATE, TIME, UNIQUEIDENTIFIER; IDENTITY(seed, step); DEFAULT; NOT NULL; PRIMARY KEY; UNIQUE. DROP TABLE [IF EXISTS], TRUNCATE TABLE. `[names]`, `"names"`, `dbo.`, `database.dbo.`.
- **INSERT:** VALUES with many rows, DEFAULT VALUES, INSERT ... SELECT, OUTPUT INSERTED.column, SET IDENTITY_INSERT. A number of IDENTITY is never given twice, also after a refused row or a restart.
- **SELECT:** TOP n and TOP (n), DISTINCT, joins, WHERE, GROUP BY, HAVING, ORDER BY (a column, a name of the list, a number), OFFSET ... FETCH, UNION, UNION ALL, EXCEPT and INTERSECT, CROSS JOIN, subqueries with IN and EXISTS, CASE, IIF, a SELECT without FROM, `SELECT @v = column`. The columns of an answer have the names and types that SQL Server gives: as written in CREATE TABLE, or the name after AS, or none for an expression.
- **UPDATE, DELETE** (with or without FROM).
- **Batches:** statements parted by `;` or by a line that begins with a statement word. DECLARE, SET @v, `@@ROWCOUNT`, `@@IDENTITY`, `SCOPE_IDENTITY()`, `@@TRANCOUNT`, `@@ERROR`, RAISERROR, THROW, `@@VERSION`, `@@SPID`, SET NOCOUNT, PRINT, `IF condition statement [ELSE statement]` and `BEGIN ... END` (the conditions are listed under New in v0.1-dev9), `EXEC sp_executesql`.
- **Functions:** ISNULL, COALESCE, NULLIF, LEN, DATALENGTH, CHARINDEX, REPLACE, SUBSTRING, LEFT, RIGHT, LTRIM, RTRIM, UPPER, LOWER, REVERSE, REPLICATE, SPACE, STUFF, STR, CONCAT, CONCAT_WS, TRIM, ABS, ROUND, FLOOR, CEILING, POWER, SQRT, SIGN, `%`, `/` (two whole numbers give a whole number), CAST and CONVERT, GETDATE, SYSDATETIME, GETUTCDATE, YEAR, MONTH, DAY, DATEPART, DATENAME, DATEFROMPARTS, DATEADD, DATEDIFF, EOMONTH, NEWID, DB_NAME, SUSER_SNAME. `a + b` joins two texts and adds two numbers.
- **Catalogue:** INFORMATION_SCHEMA.TABLES, INFORMATION_SCHEMA.COLUMNS, sys.tables, sys.databases; from v0.1-dev25 sys.views, from v0.1-dev27 sys.columns, sys.objects, sys.schemas, sys.types.
- **Transactions:** BEGIN TRANSACTION, COMMIT, ROLLBACK, and the transaction requests of a client (what `SqlTransaction` sends). A transaction works in a copy of the database; others see nothing until COMMIT. One session writes at a time: while a transaction is open, every other session waits `house~lockSeconds` (5) and then gets error 1222. A line that is cut takes its open work and its lock with it.
- **Errors** have SQL Server's numbers, classes and words: 102, 105, 137, 207, 208, 245, 515, 544, 911, 1222, 2627, 2628, 2714, 2812, 3701, 3902, 3903, 4060, 8115, 8134, 18456 and others. After a refused row (a duplicate key, a NULL, a text too long) the batch goes on, as in SQL Server; after any other error it ends.
- **Over the wire:** SQL batches, `sp_executesql` with parameters of the types above, several results in one answer, messages of many packets, NVARCHAR(MAX) in pieces, texts in UTF-16 with characters beyond the first plane.

## What differs from SQL Server

- **`a` and `A` are the same** in `=`, `<>`, `<`, `>`, IN, LIKE and joins, as in SQL Server's usual collation (Latin1_General_CI_AS, which the wire also names). From v0.1-dev8 also in PRIMARY KEY and UNIQUE, and in ORDER BY a plain text column of one table. From v0.1-dev11 also in DISTINCT and GROUP BY of a column of one table. **Still by the characters:** UNION. From v0.1-dev12 ORDER BY in a join, beside a subquery or a calculation goes without case too. Only A to Z are folded, not accented letters.
- **Refused with error 50000 and a sentence that says what:** ALTER of anything but a table or a view, FOREIGN KEY and REFERENCES, CHECK, CREATE UNIQUE INDEX, global temporary tables, stored procedures other than sp_executesql, sp_who, sp_tables, sp_columns, sp_helpdb and the prepared statement ones, TOP with PERCENT in UPDATE and DELETE, UPDATE ... FROM and DELETE ... FROM with a second table when the changed table has no key, TRY ... CATCH, SAVE TRANSACTION, a name with a blank in it, a table of another database. Nothing is passed over in silence.
- CREATE INDEX (not UNIQUE) is taken and changes nothing: an index changes no answer.
- Server cursors (`sp_cursoropen` and the like) are not there: error 2812. Statements by handle are there since v0.1-dev4, tested with this package's own client only until the .NET steps are run again; no ODBC or JDBC driver has been tried.
- No TLS, no Windows login, no MARS, no bulk copy, no VARBINARY, no XML type, no DATETIMEOFFSET columns (a parameter of that type is taken as its date and time).
- A VARCHAR column holds any character (it is kept as UTF-8), but over the wire it is Windows-1252, as in SQL Server: a character outside it arrives as `?`. Use NVARCHAR for such texts. MONEY goes over the wire as a decimal.
- A table of another database can be read (SELECT) by its three-part name; INSERT, UPDATE and DELETE into another database, and one SELECT over tables of two databases, are refused.
- A date that is compared with a text is compared as a text in the form `YYYY-MM-DD HH:MM:SS.fff`. `Made > '2026-12-31'` is right; `Made = '31 Dec 2026'` is not.
- FLOAT is kept as a decimal number, exact, not as a binary one.
- Isolation is one writer and a copy: no session reads while another has a transaction open. A transaction copies its database once; this is made for tests and small databases.
- IDENTITY numbers of a transaction that is rolled back are given again (SQL Server does not give them again).
- A subquery that needs the outer row is asked once for each different set of values from the outer rows (v0.1-dev27), so a large table with many different values is slow. CROSS APPLY and OUTER APPLY (v0.1-dev28) work the same way.

## How it was tested

    sh run_tests.sh        # REXX_PATH: src of this package, of nosqlserver v0.94-dev22 and what that needs

- `tests/test_dialect.rex`: 723 checks of T-SQL without a wire.
- `tests/test_functions.rex`: 310 checks of functions, arithmetic and types.
- `tests/test_wire.rex`: 105 checks over a real socket with `TdsClient`: every type there and back, NULL in every type, 302 rows over many packets, errors, parameters, transactions seen from a second line, a cut line, names and passwords.
- `tests/witness/witness_pytds.py`: python-tds 1.17.1, a TDS client by a third party, logs in, makes a database and a table, inserts with typed parameters (a text with ë and €, a Decimal, a datetime, a UUID, a float, a date, a number of ten digits, 5000 characters), reads them back as Python's own types, gets five errors with SQL Server's numbers, two results in one answer, and a rollback and a commit through its own transaction calls. Its output is `tests/witness/witness_pytds.out` (of v0.1-dev4: one line differs from dev3, the identity is now a Decimal). It is not run by Autobuild (the build machine need not have python-tds).
- The expected answers are from Microsoft's documentation of T-SQL and of TDS ([MS-TDS]). Nothing was compared with a real SQL Server. Real .NET clients were run against v0.1-dev1 and v0.1-dev6 by lane rexxmas-dotnet (above); later versions were not run with them.
