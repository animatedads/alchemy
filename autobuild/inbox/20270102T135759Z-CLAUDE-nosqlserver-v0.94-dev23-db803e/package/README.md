# NoSQLServer v0.94-dev23: what is stored comes back, tables keep their constraints, texts are texts, windows

Architecture: Tom Dyer ("Get a fix of as many underlying bugs which can be found in nosqlserver out please", 2 January 2027). Code of this increment and this text: Claude (Opus 5.6), lane mssql-front, on v0.94-dev22. The change journal is Muse's; one statement in its triggers was changed (see SQLite below).

**Data that was damaged without an error (file engine). Mended for what is written from now on:**

| stored | until dev22 |
|---|---|
| a text that begins and ends with `"`, such as `"q"` | its marks were lost and the line in the file was broken, so that **this row and rows after it were read wrongly** |
| a text of digits with blanks around it: `' 7'`, and `'1'` in a CHAR(4) | the blanks were lost |
| the byte FD | refused; it can be stored now |

The cause is the CSV writer of ooRexx, which takes the first for a text that is quoted already and the second for a number. Both are now marked with the escape of dev18. A table made before dev18 has no escapes: there the first is refused with a message. **A file that was damaged is not repaired.**

**CREATE TABLE accepted these and did not keep them:**

- `DEFAULT`: the column got NULL. `INSERT` takes it now for a column that it does not name, for the word DEFAULT in VALUES (this was the text `DEFAULT`) and for `INSERT INTO T DEFAULT VALUES`; `UPDATE ... SET A = DEFAULT` too. CURRENT_DATE, CURRENT_TIME and CURRENT_TIMESTAMP are done.
- `CHECK (...)`, of a column or of the table: nothing was checked. A false CHECK refuses the row now, unknown does not. One with a subquery, or with a name that is no column, is refused when the table is made.
- `CONSTRAINT name ...` without the Db2 flavour, and `FOREIGN KEY (A) REFERENCES T (B)`, became columns with the names CONSTRAINT and FOREIGN. They are constraints now.
- `DECIMAL(7, 2)` with a blank in it, and `VARCHAR (10)`, lost their numbers.
- `REFERENCES T` without a column takes the primary key of T. A table may refer to itself (`MANAGER REFERENCES EMP`), with NO ACTION or RESTRICT.

**Wrong answers and wrong changes, now right:**

- **Texts were compared as numbers, or without the blanks before them.** In a column of texts '10' came after '9', and ' ab' after 'a', in ORDER BY, `<`, `>`, BETWEEN, MIN and MAX; '1' and '1.0' of two columns were equal. This limit was named in the sphere; it is gone.
- **Keys.** 'ab' and 'ab ' in a CHAR or a Db2 VARCHAR, and 'a' and 'A' in a caseless column, are one key in PRIMARY KEY and UNIQUE. `UPDATE` and `DELETE ... WHERE KEY = 'ab'` did not find such a row by its key and changed nothing.
- **Joins** of DECIMAL with DECIMAL or INTEGER (1 and 1.00), and of CHAR with VARCHAR, lost rows.
- `N > 1.5` and `N = 2.0` for an INTEGER column said "Invalid INTEGER" in places.
- `ON UPDATE CASCADE` with `SET ID = ID + 1`: the children of 1 went to 2 and then, with those of 2, to 3. `SET ID = ID + 1` of a parent with NO ACTION was refused although every child had its parent afterwards.
- An `UPDATE` with computed values of a parent table changed row by row: when one row was refused, those before it stayed changed. It is all or nothing now.
- `UPDATE W SET W.N = ... FROM T W` was refused.

**The writable SQLite engine:**

- CHAR(n), VARCHAR(n) and DECIMAL(p,s) keep their sizes in the file (`CHAR(4) COLLATE RTRIM`, `DECIMAL(7,2)`). Before, they were TEXT and REAL: `C = 'ab '` found nothing, values were not cut to two places, and nothing was too long. A file made before keeps its old columns.
- An UPDATE with computed values is one batch. Before, each row was a write of its own, and a failure left the rows before it changed.
- A DELETE that reached other rows by `ON DELETE CASCADE` or `SET NULL` could fail with "UNIQUE constraint failed: __nosql_gen.table_name": SQLite gives the conflict rule of the outer statement to the statements of a trigger, so `INSERT OR IGNORE` in the trigger of the change journal was an `INSERT OR ABORT`. It is `INSERT ... SELECT ... WHERE NOT EXISTS` now. The journal's contents are the same.
- Foreign keys are looked at when a statement is done, not after each of its rows (`native/nosqlsqlitewriter.cpp`; build the library again). A violated constraint is `.Error~CONSTRAINT`, no longer `STORAGEERROR`. The parent table must exist.

**New: windows.** `SUM`, `COUNT`, `AVG`, `MIN`, `MAX`, `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `PERCENT_RANK`, `CUME_DIST`, `NTILE`, `LAG`, `LEAD`, `FIRST_VALUE`, `LAST_VALUE`, with any number of terms in PARTITION BY and ORDER BY, NULLS FIRST or LAST, and `ROWS` or `RANGE BETWEEN`. RANGE with a number, named windows and FILTER are refused.

**A publication that was killed** between two steps left `<root>.txpublish.yaml.new-??????` behind for ever. That file is now made inside the copy that is thrown away.

**What can touch your work:** a CREATE TABLE with a CHECK or a DEFAULT now does what it says, so a row can be refused that was taken before. A front that applies DEFAULT or CHECK itself can go on doing so. ORDER BY of texts of digits gives another order than before. A table that already holds 'a' and 'A' as two keys stays readable, but no row with either key can be added.

**Still refused, with a message:** foreign keys of more than one column; ON DELETE or ON UPDATE SET DEFAULT; CASCADE and SET NULL of a table to itself (file engine); functions in a CHECK that this engine does not have, such as ABS and MOD; UPDATE and DELETE of a SQLite table without a primary key; LATERAL.

**How it was tested:** random statements, given to this package and to SQLite. On the final code, ten fresh seeds each: constraints, foreign keys and transactions in three flavours, 5,886 comparisons; CHAR, VARCHAR, DECIMAL, DATE, keys and caseless texts in four flavours, 3,893; queries 4,678; windows 1,096. Five answers differed. One is a quotient kept with nine digits, three are windows over rows of equal order, where either answer is right, and one query took the SUM of a text, which SQLite calls 0. Texts of quotation marks, blanks, control characters and bytes above 7F: 1,920 changes, each read back. SQLite is the judge here, not Db2.

**The packages that stand on it** were run on this version, unchanged: Ganger (mssqlshim v0.1-dev34) 1,138 checks and six seeds; AlchemyOS4 (v0.1-dev98) 66 programs with 7,389 checks and six seeds, one difference that is the front's own and was there on dev22; Ringer (msqlshim v0.22-dev5) its whole suite, twice; the text extender (v0.1-dev4) its five tests. In Ringer and its tests only the expected version number was changed.

Tests: `tests/v094_constraints.rex` (three flavours) and `tests/v094_round_trip.rex`, in integration.json as `constraints` and `round-trip`. All 24 tests of the package pass here.

---

# NoSQLServer v0.94-dev22: queries read as a tree

Architecture: Tom Dyer ("Get a fix of as many underlying bugs which can be found in nosqlserver out please", 2 January 2027). Code of this increment and this text: Claude (Opus 5.6), lane mssql-front, on v0.94-dev21. The change journal is Muse's.

**The cause.** A SELECT was read by looking for its words, with one method for each shape. Where two shapes met, the query was refused or answered wrongly. Mending each shape alone would have gone on for ever, so there is now a reader of whole queries: `SQLGeneralQuery`, at the end of `src/NoSQLServer.cls`. It has a scanner, a parser, names that are looked up in their own query and then in the queries around it, and an evaluation. Values are compared by the same rules as before (`DatabaseColumn~compare`), and the same functions are called.

**Who answers what** (`executeSelect`, `generalFirst`): the new reader answers first where the old methods were wrong, and after them where they refuse. Everything else goes the way it went, with its indexes and its access paths. When neither can do it, the message is the one it always had.

**Wrong answers until dev21, without an error. Now right:**

| query | until dev21 |
|---|---|
| `SELECT E.ID, (SELECT MAX(X.N - E.N) FROM E X) FROM E` | E.N was taken from the row of X: always 0 |
| `... WHERE O.N < (SELECT SUM(X.N * O.K) FROM A X)`, also AVG | no row |
| `SELECT ... FROM A P, A Q WHERE P.ID = Q.ID` (one table twice behind a comma) | WHERE was ignored, or rows were missing |
| `UNION ALL` | equal rows were lost |
| `SELECT NOPE, COUNT(*) ... GROUP BY ID`, `SUM(NOSUCH)`, a wrong name over a join | the text NOPE, or NULL; now refused |
| `DISTINCT`, `GROUP BY`, `COUNT(DISTINCT)`, `UNION` on a Db2 VARCHAR or a caseless column | 'ab' and 'ab  ' (or 'AB') were two values |
| `DISTINCT`, `GROUP BY`, `COUNT(DISTINCT)` and `UNION` of numbers | 1 and 1.00 were two values |

**Values that UPDATE, DELETE or INSERT ... SELECT stored or took by such a query are not mended by this version.**

**Refused until dev21, and done now:** `UPDATE T SET A = 'x' FROM ...` (the text was taken for a column); two or more set operators in one query, INTERSECT ALL and EXCEPT ALL; a query in parentheses anywhere in FROM, also joined; MIN, MAX, SUM, COUNT of an expression; `10 - SUM(C)`; ORDER BY a number, an expression or a column that is not in the list; HAVING with IN; `N + 1 IS NULL` and `NULL IS NULL`; CASE in a condition and in a CASE; COALESCE and NULLIF in WHERE; EXISTS and IN (SELECT ...) beside OR; ANY and ALL with a related subquery; LIKE ... ESCAPE; JOIN ... USING; `N > 3.5` for an INTEGER; WITH a list of names; UPDATE and DELETE with an alias, with CASE, and with any subquery, also without a primary key; `UPDATE T SET (A, B) = (SELECT ...)`. A subquery in UPDATE and DELETE sees the rows as they were before the statement.

**The order of the columns:** `DatabaseResult~columnNames` has the names in `row~values` in the order of the SELECT list, or .nil when it is not known (`SELECT *`, no row). A row itself is a table without an order, and a front that guesses the order can give two columns in each other's place.

**Time**, tables of 2,000 rows here: EXISTS with a related subquery 522 s before, 0.4 s now; `FROM A, B WHERE A.ID = B.AID` made every pair of rows first and ran out of memory, 0.6 s now. Searches, joins and groups that were right before take the time they took.

**What can touch your work:** a query that was refused can give rows now. A misspelt name in a query with a sum, a group or a join is refused now. A UNION, a DISTINCT and a related subquery read their tables through the new reader, so `accessPath` can be `GENERAL_QUERY`, `UNION_ALL` or `UNION_DISTINCT`; one line of `tests/v059_join_on_scalar_subquery_smoke.rex` was changed for that.

**Still refused, with a message:** SUM, COUNT, MAX ... OVER (ORDER BY ...) and ROW_NUMBER with two terms of order; correlated queries in FROM (LATERAL); GROUPING SETS, ROLLUP and CUBE beside what only the new reader can do.

**How it was tested:** random queries, given to this package and to SQLite: 3,399 and, on the final code, 1,303 more, no difference. Of them every one over a table read twice, and joins of three tables. Ganger (mssqlshim v0.1-dev33), AlchemyOS4 (v0.1-dev97), Ringer (msqlshim v0.22-dev5) and the text extender (v0.1-dev4) were run on it: Ganger 1,138 checks and six seeds, AlchemyOS4 66 programs with 7,386 checks and six seeds, Ringer its whole suite, the text extender its five tests. Six checks of the two fronts expected zeros too many or too few behind the point (20.0000, or 20, where 20.00 is right); their numbers were the same. One query of the six seeds of AlchemyOS4 had its two columns in each other's place: that is a fault of AlchemyOS4, which guesses the order, and is mended there with `columnNames`.

Tests: `tests/v094_query_tree.rex` (181 checks, in integration.json as `query-tree`), for the plain and the Db2 flavour. All 22 tests of the package pass here.

---

# NoSQLServer v0.94-dev21: columns of GROUP BY in HAVING, and beside an aggregate

Architecture: Tom Dyer ("Continue", 1 January 2027, 19:45, in answer to the question whether these two wrong answers may be mended here). Code of this increment and this text: Claude (Opus 5.6), lane mssql-front, on v0.94-dev20. The change journal is Muse's. This version mends the two faults that the section of dev20 names as wrong answers, and changes nothing else.

**The faults.** In every version before, without an error:

| query | until dev20 | right, and now |
|---|---|---|
| `SELECT ID FROM P GROUP BY ID HAVING ID = 1` | no row | the row of 1 |
| `SELECT ID, SUM(C) + ID FROM P GROUP BY ID` | NULL | the sum |
| `SELECT ID, COALESCE(SUM(C), ID) FROM P GROUP BY ID`, when SUM(C) is NULL | the text `ID` | the value of ID |

With `ID NOT IN (SELECT ... HAVING ...)` the first one found every row, also in a DELETE. **Rows that were deleted so, and values that INSERT ... SELECT stored so, are not mended by this version.**

**Now**
- **HAVING** takes a column of GROUP BY as its value, also with OR, NOT, parentheses, BETWEEN, IS NULL, LIKE and arithmetic, and `SUM(C) IS NULL`. A comparison of aggregates with numbers goes the way it went before (`evaluateHavingPredicate`). For the rest the aggregates are worked out first, and the predicate parser does what is left (`havingHolds`).
- **A name that is no column of GROUP BY is refused** in both places, with "HAVING expression is outside the supported aggregate surface" or "Aggregate expression is not implemented". Before, it was taken for a text or for NULL.
- In GROUPING SETS, ROLLUP and CUBE such a column is refused in both places: a column has no one value there.

**What can touch your work:** a HAVING that gave no row, or was refused, can give rows now. A misspelt name in HAVING is refused now and gave no row before. `HAVING ID + 1 = 2`, which dev20 refused, is worked out; one line of `tests/v094_arithmetic_order.rex` was changed for it.

**Seen, and left for Muse:**
- `SELECT M FROM A UNION ALL SELECT K + 1 FROM B` loses equal rows when the columns of the parts have different names or are computed. **A wrong answer without a message.**
- `SELECT NOPE, COUNT(*) ... GROUP BY ID`: a name that is no column is answered as the text `NOPE`.
- Refused with a message, as before: an expression that begins with a column or a number (`ID + SUM(C)`), MIN, MAX and COUNT of an expression, a list in IN within HAVING.

**How it was found:** random queries, given to this package and to SQLite. Of 1,500 such queries on dev21 the two faults of this section did not come again.

Tests: `tests/v094_grouped_columns.rex` (114 checks, in integration.json as `grouped-columns`): 88 of them fail on dev20. All 21 tests of the package pass here.

---

# NoSQLServer v0.94-dev20: the order of arithmetic in SELECT and in UPDATE ... SET

Architecture: Tom Dyer ("Yes", 1 January 2027, 15:48, to the question whether this chat may mend this fault). Code of this increment and this text: Claude (Opus 5.6), lane mssql-front, on v0.94-dev19. The change journal is Muse's. This version mends one fault (REQ-00018461) and changes nothing else.

**The fault.** Until dev19 a SELECT list and the SET of UPDATE worked an expression out in the wrong order. WHERE was right since dev19. With C = 3:

| expression | until dev19 | right, and now |
|---|---|---|
| `2 * C + 1` | 8 | 7 |
| `10 - C - 1` | 8 | 6 |
| `10 - C + 1` | 6 | 8 |
| `C + 2 * C` | 15 | 9 |
| `24 / 4 / 2` | 12 | 3 |

**UPDATE and INSERT stored the wrong number, without an error. Numbers that an older version stored so are not mended by this version.** Nothing in a table says how a number came about. Who used UPDATE ... SET, INSERT ... VALUES or INSERT ... SELECT with two or more operators in one expression, and without parentheses, should work those columns out again. An expression with one operator was right, and so was `C * 2 * 3` or `C + 1 + 2`.

**Now** `*` and `/` come before `+` and `-`, equal ones go from the left to the right, and parentheses come first: in a SELECT list, SET, VALUES, INSERT ... SELECT, CASE, the arguments of functions and of SUM and AVG, arithmetic with aggregates, and over joins. All of them ask one method, `arithmeticSplit`. A predicate has its own parser (`parseValueExpression`, `parseValueTerm`); the two are held together by a test, which puts each expression into SELECT, SET and WHERE.

Also mended, because the same lines were wrong:
- **HAVING** with arithmetic: `HAVING SUM(C) * 2 + 1 = 7` gave no row and no error. It is worked out now. A column beside the aggregates, `HAVING ID + 1 = 2`, is refused: it would have been NULL.
- A sign before a value: `-C + 10`, `2 * -C`, `10 - -C` were refused in SELECT and SET, and right in WHERE. `1E-1 * 10` was parted inside of the number.
- Arithmetic beside CASE: `1 + CASE WHEN C - 1 = 2 THEN 5 ELSE 0 END`, `CASE ... END * 2`.
- `SET R = (C)` was refused.

**What can touch your work:** every number that was wrong is another one now. A test that expected the wrong number must be changed. Parentheses that were written to get around the fault do no harm.

**Seen, and left for Muse:**
- Refused with a message, as before: `10 - SUM(C)` in a SELECT list (the aggregate has to come first), MIN and MAX of an expression, expressions in ORDER BY, ABS.
- `SELECT ID, SUM(C) + ID ... GROUP BY ID`: a column beside an aggregate in one expression is taken for NULL, without a message. **That is a wrong answer.**
- `SELECT ID FROM P GROUP BY ID HAVING ID = 1` gives no row and no message: a column without an aggregate is not looked up in HAVING. **A wrong answer too.**
- `||` is worked out after `+` and `-` in SELECT and SET, and on one level with them in a predicate.

Tests: `tests/v094_arithmetic_order.rex` (933 checks, in integration.json as `arithmetic-order`): 349 of them fail on dev19. 150 expressions in it are made by chance and compared with what ooRexx makes of them. All 20 tests of the package pass here.

---

# NoSQLServer v0.94-dev19: arithmetic in WHERE, and text columns that compare without regard to case

Architecture: Tom Dyer ("Continue", 31 December 2026). Code of this increment and this text: Claude (Fable 5.2), lane as400-platform, on v0.94-dev18. The change journal is Muse's. Both were wanted by the SQL Server front (package mssqlshim); the first is for every user of the database.

1. **`+`, `-`, `*` and `/` in a predicate.** `WHERE Qty * Price > 100` said "Unsupported predicate operator: *". Now a value in a predicate may be a sum, a difference, a product or a quotient, with parentheses, `*` and `/` before `+` and `-`, and a minus before a name or a parenthesis. In WHERE of SELECT, UPDATE and DELETE, in ON, HAVING, BETWEEN and IN lists, on one table and over a join. Arithmetic with NULL is NULL. A text that is no number, and a division by zero, end the statement with a message.
   - The words are parted at `+`, `*` and `/` also when no blank stands there (`QTY*PRICE>7`). A `-` is the sign of a number where a value cannot end before it (`QTY = -5`, `QTY > -1`), and the operator elsewhere.
   - `(` at the start of a comparison is tried as a group of predicates first, `(A = 1 OR B = 2)`, and then as a value, `(A + 1) * 2 > 5`.
   - No index is used for a comparison with arithmetic in it; every row is read.
2. **Caseless text columns.** `NoSQLServerSQL~caselessTexts` (and the same attribute on the Db2 personality, which hands it on). While it is `.true`, a VARCHAR, CHAR or TEXT column that CREATE TABLE makes is caseless: `caseless: true` in `table.yaml`. In such a column `a` and `A` are the same in `=`, `<>`, `<`, `>`, IN, LIKE, a column beside a column, an expression that holds the column (`NAME || 'x'`, `UPPER(NAME)`), and in joins of the file engine. The text itself is kept as it was written. The table says how it compares, so every session reads it the same way; **a table made without the switch compares by the characters, as before, and the switch is off unless someone sets it.**

**What can touch your work**
- A predicate that had `+`, `*` or `/` inside a word without quotes was one word and is now parted. A name of a column cannot hold these signs in SQL, so no correct statement changes.
- Nothing else: both are new behaviour that was a refusal or is behind a switch.

**Not done:** PRIMARY KEY and UNIQUE of a caseless column still tell `Ann` from `ann`. ORDER BY, DISTINCT and GROUP BY of a caseless column go by the characters. Only the letters A to Z are folded. The joins of the other engines go by the characters.

Tests: `tests/v094_where_arithmetic.rex` (57 checks, in integration.json as `where-arithmetic`). All 19 tests of the package pass here.

---

# NoSQLServer v0.94-dev18: numbers of any length, texts as they went in, SQL words in a text, one-value subqueries

Architecture: Tom Dyer ("Continue", 31 December 2026). Code of this increment and this text: Claude (Fable 5.2), lane as400-platform, on v0.94-dev17. The change journal is Muse's. Four of the five faults that lane mysql-front found against a real MySQL 8.0.46 (REQ-00016815) are repaired here. The first two gave wrong data without an error.

1. **Numbers are worked out with 40 digits**, not with the nine of ooRexx (`::options digits 40` in `NoSQLServer.cls` and the Db2 personality). `SUM` over one row of 99999999.99 gave 100000000; `100000000000000.01 = 100000000000000.02` was true, so an UPDATE or DELETE with `=` or `>` could reach the wrong rows. Now exact in comparison, SUM, AVG, MIN, MAX, ORDER BY, BETWEEN, IN and arithmetic.
   **A quotient** that comes out even is kept whole (`10 / 4` is `2.5`). One that does not has nine significant digits, as it always had (`1 / 3` is `0.333333333`), or two digits behind the point when it has more than seven before it (`200000000000 / 3` is `66666666666.67`; it was `6.66666667E+10`).
2. **A carriage return in a text is kept** (file engine). The data file is read by lines, and that took every `0D` before `0A` away: a text from a browser form lost them. A table made by dev18 has `escapes: true` in `table.yaml` and keeps a carriage return as ESC `r`, and an escape character (`1B`) as two.
3. **The text `\N` is a text.** It came back as NULL, because it is spelled like the null token of the data file. In a table with `escapes: true` it is kept as ESC `0` and the text. NULL is still NULL.
   **A table made before dev18 has no such key and is written and read exactly as before**; make it again to get 2 and 3. A dev17 that reads a table made by dev18 sees the escapes as they are in the file.
4. **SQL words inside a quoted text are data** in these places: `WHERE NAME = 'a LEFT JOIN b'` said "LEFT JOIN requires joined table" (also INNER, RIGHT, FULL, NATURAL and plain JOIN), and `'NOT IN (SELECT 1)'` or `'(SELECT MAX(ID) FROM T)'` in the WHERE of SELECT COUNT, UPDATE and DELETE said "Correlated scalar subquery ... could not be evaluated". The words are now looked for outside of quotes.
5. **New: a subquery that stands for one value, in the WHERE of a plain SELECT:** `WHERE ID = (SELECT MAX(ID) FROM V)` said "Unexpected predicate token: SELECT". It is worked out once when it needs nothing of the outer row. No row is NULL; more than one row or column is an error.

**What can touch your work**
- A result that was rounded to nine digits is now exact: `12345.678 * 1000.5` is `12351851.839`, not `12351851.8`; a large number is no longer shown with an exponent. A test that expected the rounded number must be changed.
- Lane mysql-front (Ringer) stores a carriage return and `\N` with an escape character of its own. In a table made by dev18 that still works: its escape character is kept as two and comes back as one.

**Not repaired:** fault 5 of the report (kill -9 while a publication removes its backup leaves `<root>.backup-??????`). A real join whose ON or WHERE holds a quoted text with JOIN in it was not tested. The other engines (SQLite, objects, JSON) keep texts in their own way and were not changed.

Tests: `tests/v094_exact_values.rex` (96 checks, in integration.json as `exact-values`). All 18 tests of the package pass here.

---

# NoSQLServer v0.94-dev17: the Db2 flavour compares VARCHAR as Db2 does, keeps DECIMAL(p,s), and has VALUES

Architecture: Tom Dyer ("Continue", 31 December 2026). Code of this increment and this text: Claude (Fable 5.2), lane as400-platform, on v0.94-dev16. The change journal is Muse's. Nothing here was compared with a Db2 or an IBM i.

1. **A VARCHAR made through the Db2 personality compares without the blanks at its end**, as a CHAR does since dev15: `V = 'AB'` finds `AB` and `AB  `. Db2 compares two texts as if the shorter were filled with blanks. In `=`, `<>`, IN, a column beside a column, and the WHERE of UPDATE and DELETE. The blanks are kept: `LENGTH(V)` and `V || '!'` have them, and LIKE sees them. The column says how it compares (`padded: true` in `table.yaml`), so the plain SQL layer reads such a table the same way, and **a table made before dev17, or by the plain SQL layer, compares exactly as before.**
2. **Joins know it** (file engine): `A JOIN B ON A.V = B.W`, the same with a comma and WHERE, and LEFT JOIN take `AB` and `AB ` as one key when one of the two columns is a CHAR or such a VARCHAR. Up to dev16 a CHAR(4) joined to a VARCHAR found nothing. For these columns no join map is used; all rows of both tables are read.
3. **DECIMAL(p,s) keeps p and s** (`precision`, `scale` in `table.yaml`; DEC and NUMERIC too; `DECIMAL(p)` is `DECIMAL(p,0)`; `DECIMAL` alone keeps any number, as before). Through the Db2 personality:
   - digits behind the point beyond s are cut off, without an error and without rounding (`1.239` in DECIMAL(5,2) is `1.23`);
   - more than p - s digits before the point are refused: `CONSTRAINT: Value out of range for column P: 1000, and the column is DECIMAL(5,2)` (SQLSTATE 22003 in Db2). Nothing of the statement is kept;
   - the number is kept with s digits behind the point (`1.5` is `1.50`), as Db2 shows it.
   In INSERT, UPDATE with a written and a computed number, and INSERT from SELECT. The plain SQL layer does not refuse and does not cut, as before.
4. **VALUES is a statement** (Db2 personality): `VALUES 1`, `VALUES 1 + 2, 'A' || 'B'`, `VALUES (1, 'A')`, `VALUES (1, 'A'), (2, 'B')`. One row for each group; the columns are named `1`, `2`, ... A special register, a function and arithmetic may stand in it. It said "Unknown SQL statement keyword: VALUES"; only `VALUES CURRENT DATE` and the other registers alone were known (they keep the register as the name of the column).
5. **A repair:** `SELECT USER AS U, 1 AS ONE FROM SYSIBM.SYSDUMMY1` gave one column whose name was the rest of the list.

**What can touch your work**
- A DECIMAL(p,s) column of a table made by dev17 gives `1.50` where it gave `1.5`. The number is the same; a test that compares the characters must be changed.
- A number too large for its DECIMAL(p,s) is now an error through the Db2 personality.
- Tables made before dev17 are not changed by any of this.

**Not as in Db2:** DISTINCT, GROUP BY, COUNT(DISTINCT) and UNION take `AB` and `AB  ` in a VARCHAR as two values (a CHAR is filled, so there they are one). `<` and `>` of texts are those of ooRexx, as before. The joins of the other engines (SQLite, objects, federation) go by the characters. The writable SQLite engine keeps no length, no precision and no way of comparing: its columns come from SQLite's own schema. SMALLINT, INTEGER and BIGINT have no range.

Tests: `tests/v094_db2_values.rex` (89 checks, in integration.json as `db2-values`), `tests/v094_db2_columns.rex` (96). All 17 tests of the package pass here.

---

# NoSQLServer v0.94-dev16: comparing columns, CHAR on either side, text functions in WHERE

Architecture: Tom Dyer ("yes continue", 30 December 2026). Code of this increment and this text: Claude (Fable 5.2), lane as400-platform, on v0.94-dev15. The change journal is Muse's. Found when the AS/400 platform began to keep its fields as CHAR(n).

1. **`WHERE A = B` with two columns of one table** failed in every version: "Object a TABLEDEFINITION does not understand message RESOLVE". `SQLColumnComparisonPredicate` now reads a table by its own definition too. In SELECT, UPDATE and DELETE.
2. **A CHAR column compares without its filling blanks on either side:** `'AB' = C` found nothing in dev15 (`C = 'AB'` did), and CHAR beside VARCHAR (`C = V`, `V = C`) is equal when the characters are.
3. **TRIM, LTRIM, RTRIM, CONCAT, LEFT, RIGHT and LENGTH in WHERE.** Since dev14 they were in the list of SELECT and in INSERT and UPDATE only; in WHERE they said "Unsupported SQL function". A function that a package registered under one of these names is asked first.

**As in Db2, and so not changed:** `C LIKE 'AB'` does not find `AB` in a CHAR(5), because LIKE sees the blanks; `C LIKE 'AB%'` does. **Not as in Db2:** a VARCHAR compares exactly, so `V = 'AB  '` does not find `AB` (Db2 fills the shorter side with blanks for every comparison of texts).

Test: `tests/v094_db2_columns.rex` (96 checks). All 16 tests of the package pass here.

---

# NoSQLServer v0.94-dev15: the Db2 flavour keeps lengths, CHAR and DEC; SELECT takes any expression; INSERT from SELECT

Architecture: Tom Dyer, who ordered it on 30 December 2026 ("continue with those fixes, especially in the db2 flavour"). Code of this increment and this text: Claude (Fable 5.2), lane as400-platform, on v0.94-dev14. The change journal is Muse's.

The measure is what Db2 does. Nothing here was compared with a Db2 or an IBM i.

1. **A column has its length.** `VARCHAR(n)` kept no n up to dev14, so eight characters went into VARCHAR(5). `DatabaseColumn` has `length` and `fixed` now; the file engine writes them into `table.yaml` (`length: 5`, `fixed: true`), and a table made before has neither and behaves as before.
2. **The Db2 personality refuses a text that is too long** (`NoSQLServerSQL~enforceLengths`, which the personality sets): `CONSTRAINT: Value too long for column NAME: 6 characters, and the column has 5` (SQLSTATE 22001 in Db2). In INSERT, in UPDATE with a written and with a computed text, and in INSERT from SELECT. Blanks at the end do not count: the text is cut to the length. Nothing of the statement is kept. **The plain SQL layer does not refuse**, as before: set `enforceLengths` to get it.
3. **CHAR(n) and CHARACTER(n)** are a text of exactly n characters, filled with blanks; `CHAR` alone is CHAR(1). It compares without the blanks at its end (`A = 'ab'` finds `ab   `), `LENGTH(A)` is n, and in an expression it has its blanks (`A || '!'` is `ab   !`). Up to dev14 `CREATE TABLE` took CHAR and then no row could be put in ("Unsupported column type: CHAR"). `CHAR VARYING(n)` and `CHARACTER VARYING(n)` are VARCHAR(n).
4. **DEC(p,s)** is DECIMAL. The personality translated only `DEC` with a blank behind it, so `DEC(5,2)` made a table that took no row.
5. **SELECT takes any expression as an item, without AS:** `SELECT NAME || WIDE`, `SELECT N + 1`, `SELECT CONCAT(A, B)` said "Invalid projection"; only six functions were allowed with a blank in them. An item may be named without AS (`SELECT NAME SHORT`). An AS inside parentheses is not the name of the item (`CAST(N AS VARCHAR) || '!' AS T`). CAST, COALESCE and NULLIF may be part of a longer expression. `LENGTH(x)` is CHARACTER_LENGTH.
6. **INSERT INTO table [(columns)] SELECT ...**, with `*` for one table, expressions, WHERE and DISTINCT. It said "INSERT requires VALUES". No row is taken when one is refused.
7. **Special registers in every statement** (Db2 personality): in the list and the WHERE of SELECT (`SELECT USER, N FROM P`, `WHERE OWNER = USER`), in the WHERE of UPDATE and DELETE, and in the SELECT of an INSERT. In a list the value is named after the register (`USER`, `CURRENT_DATE`).
8. **A computed UPDATE is one pass on the file engine** (`FileDatabaseEngine~updateComputed`, `FileDatabaseTable~updateWhere` with a computer, class `SQLComputedUpdate`): each row gets what was computed from the row as it was. So rows may take each other's content (`SET A = B, B = A`, refused in dev14 without a key), a key may move over another (`SET N = N + 1` on 1, 2, 3), and a failure in any row leaves the table as it was. Where other tables follow by a foreign key, and on the other engines, it goes row by row as in dev14.

**What can touch your work**
- Through the Db2 personality a text longer than its VARCHAR(n) is now an error. A test that put a long text into a short column must give the column its length.
- `SELECT USER` and `WHERE X = USER` are the register in the Db2 personality, not a column named USER (as in Db2, where USER is reserved).
- A table made with CHAR(n) by dev15 keeps blanks at the end of its values.

**Not done:** the writable SQLite engine keeps no length (its columns come from SQLite's own schema) and changes only tables with a declared primary key. `VALUES 1` as a statement. Lengths of DECIMAL(p,s) are not checked.

Tests: `tests/v094_db2_columns.rex` (76 checks, in integration.json as `db2-columns`), `tests/v094_computed_values.rex` (123 checks). All 16 tests of the package pass here.

---

# NoSQLServer v0.94-dev14: a value that is computed is computed

Architecture: Tom Dyer, who ordered this repair on 30 December 2026. Code of this increment and this text: Claude (Fable 5.2), lane as400-platform, on v0.94-dev13. The change journal is Muse's.

**The fault (REQ-00017061, all versions up to dev13):** in INSERT and UPDATE only arithmetic and a subquery were computed. Of everything else the words were kept as the value, and the statement said SUCCESS:

| statement | kept up to dev13 | dev14 |
|---|---|---|
| `UPDATE P SET WIDE = WIDE \|\| 'ES'` (WIDE is `Y`) | `WIDE \|\| 'ES'` | `YES` |
| `UPDATE P SET NAME = WIDE` | `WIDE` | the value of WIDE |
| `UPDATE P SET NAME = UPPER('abc')` | `UPPER('abc')` | `ABC` |
| `INSERT INTO P VALUES(UPPER('abc'), 'A' \|\| 'B', 5)` | `UPPER('abc')`, `A' \|\| 'B` | `ABC`, `AB` |
| `INSERT INTO P VALUES(CURRENT_USER, USER, 6)` (Db2 personality) | `CURRENT_USER`, `USER` | the user, twice |

1. **What counts as computed** (`isComputedValue`): texts joined with `||`, arithmetic, a subquery, a function call, and in UPDATE the name of a column of the table. **Written out, as before:** a quoted text (`'USER'` stays the four letters), a number, NULL, TRUE, FALSE, DEFAULT, `?`, and a bare word that is no column.
2. **What cannot be computed is refused** with SQLUNSUPPORTED, in INSERT and in UPDATE, and nothing is changed. Before, it was kept as text. A statement that relied on that (a function name stored as a text without quotes) must now quote it.
3. **New in the evaluator:** `CONCAT(a, b, ...)`, `TRIM`, `LTRIM`, `RTRIM`, `LEFT(text, n)`, `RIGHT(text, n)`. A function that a package registered under one of these names is asked first, as for all names.
4. **Special registers in INSERT and UPDATE** (Db2 personality): `USER`, `CURRENT USER`, `CURRENT_USER`, `SESSION_USER`, `SYSTEM_USER`, `CURRENT DATE`, `CURRENT TIME`, `CURRENT TIMESTAMP`, `CURRENT SCHEMA`, `CURRENT SERVER`, with a blank or an underscore, behind VALUES and behind SET (also in the WHERE of an UPDATE). Not inside a quoted text, not where a column of that name is set (`USER = ...`), not before a parenthesis.
5. **A computed UPDATE on a table without a primary key** works (file engine). It was refused: "Expression UPDATE requires a primary key". A row is found by all that it holds, exactly (`SQLExactRowPredicate`: the same characters, NULL is NULL, `'1'` is not `'1.0'`). Rows that hold the same get the same, in one step. When the new content of one row is the old content of another that still waits, the other goes first, so that no row is changed twice. **Refused, before anything is changed:** rows that take each other's content in a circle (`SET A = B, B = A` on rows `1,2` and `2,1`); that needs a primary key.
6. **Unchanged:** the writable SQLite engine changes only tables with a declared primary key and says so. On a table with a primary key the computed UPDATE goes row by row by the key, as before.

**Not repaired here, from the same report:** a text longer than its column is kept (CHAR(10) takes 11 characters; Db2 says SQL0404). `INSERT INTO a SELECT ... FROM b` and `SELECT A || B` are refused as before.

Test: `tests/v094_computed_values.rex` (112 checks, file engine and SQLite), in integration.json as `computed-values`. All 15 tests of the package pass here.

---

# NoSQLServer v0.94-dev13: SQLite's indexes are used

Architecture: Tom Dyer. Code of this increment and this text: Claude (Opus 5.6), 29 December 2026, on v0.94-dev12. The change journal is Muse's.

1. **Searches, UPDATE and DELETE on SQLite use an index where that is quicker.** Any index of the file serves: made by `CREATE INDEX`, by another program, or by SQLite itself for PRIMARY KEY and UNIQUE. Nothing has to be switched on. A range of an `INTEGER PRIMARY KEY` is read without an index.

   | 2,000 rows, measured here | dev12 | dev13 |
   |---|---|---|
   | `NAME = 'name77'` (index) | 0.7 s | 0.02 s |
   | `CITY = 'city5'`, 21 rows (index) | 0.65 s | 0.06 to 0.1 s |
   | `ID BETWEEN 5 AND 9` | 0.7 s | 0.05 s |
   | `UPDATE ... WHERE ID = 77` | 0.85 s | 0.05 s |
   | `changedSince`, the last 5 changes | 0.64 s | 0.03 s |

2. **When it is used:** `=`, `<`, `<=`, `>`, `>=`, `BETWEEN`, `IN` with values, and `LIKE 'abc%'` on the first column of an index, joined by AND; by OR when each side can be answered so. **Not** for `<>`, NOT, `IS NULL`, a comparison with a function, ORDER BY, or the reading of joined tables; not when more than about one row in five may fit; not with an index that is partial, DESC, by COLLATE or on an expression. Then all rows are read, as before. `accessPath` says which: `SQLITE_NATIVE_INDEX_SEEK`, `SQLITE_NATIVE_ROWID_RANGE`, `SQLITE_NATIVE_SCAN`.
3. **The answers are those of a scan.** SQLite orders its keys by other rules than NoSQLServer compares by. So the index only names rows, with some to spare, and the whole WHERE is evaluated on each. One difference: a stored value that does not fit its column (a text in an INTEGER column) makes a scan report an error; a search by an index reports it only if it meets that row.
4. **A repair: a key of two or more columns with an INTEGER among them.** `WHERE A = 10` on `PRIMARY KEY (A, B)` looked for the row with rowid 10 and found nothing, or too few rows, and said SUCCESS. Now right.
5. **Db2 names for each SQLite database.** Constraint names are kept in `<database>.db2.yaml`, not in one file for the folder. Names in the old file are still found. Which indexes there are is read from the database itself, so those of other programs are in `SYSCAT.INDEXES` too.

Tests: `v094_sqlite_index_path.sh` (random files made by SQLite, each search by index and by a plain loop), `v094_sqlite_index_write.rex`, `v094_db2_sqlite_folder.rex`.

---

# NoSQLServer v0.94-dev12: keys by number, CREATE INDEX on SQLite, faster Db2 inserts

Architecture: Tom Dyer. Code of this increment and this text: Claude (Opus 5.6), 29 December 2026, on Muse's v0.94-dev10 and its repair v0.94-dev11.

1. **Keys go by the number, not by how it is written** (file engine, INTEGER and DECIMAL). A single-row INSERT of `1.0` beside a key `1`, or `01` beside `1`, is refused; it was accepted up to dev11. `UPDATE` and `DELETE ... WHERE K = 1.0` now find the row `1`; before, they said SUCCESS and changed nothing. Exact at any length. Test: `tests/v094_decimal_keys.rex`.
2. **A table that already holds one key twice** no longer goes by the primary key cache, which would hide one of the two rows. All rows are read for it, so both can be found and one of them deleted.
3. **CREATE INDEX and DROP INDEX through the Db2 personality on SQLite** stopped with Error 97. They now make and drop a real SQLite index. SQLite keeps it, and other programs use it; this engine's own reads do not, so it makes them no faster. Test: `tests/v094_db2_sqlite_index.rex`.
   `SYSCAT.INDEXES` and `SYSCAT.INDEXCOLUSE` list the index.
4. **INSERT through the Db2 personality** no longer grows with the square of its length: 200 rows on SQLite 1.1 s (dev11: 8.5 s), 400 rows 2.4 s.

Known (repaired in dev13): names of Db2 indexes and constraints are kept in `db2-personality.yaml` in the folder of the database. Two SQLite files in one folder share it.

---

# NoSQLServer v0.94-dev11: one number is one key again

Architecture: Tom Dyer. This repair, its test and this text: Claude (Opus 5.6), 29 December 2026. Everything else is Muse's v0.94-dev10, unchanged.

In dev10 (file engine) an INSERT of several rows accepted `7` and `7.00` as two values of a DECIMAL PRIMARY KEY or UNIQUE column, and an UPDATE could make the same duplicates. The new hashed keys were made with `+ 0`, which keeps trailing zeros in ooRexx; now with `/ 1`, which takes them off. Test: `tests/v094_decimal_keys.rex`.

**Tables written by dev10:** look for such duplicates in DECIMAL keys. dev11 refuses the next INSERT of several rows into a table that holds one.

Known and not changed here, the same in dev9: a single-row INSERT of `1.0` beside a DECIMAL PRIMARY KEY `1` is accepted.

---

# NoSQLServer v0.94-dev10: performance fixes merged on published dev9

Architecture: Tom Dyer. Dev10 (Muse, 29 Dec 2026): Muse's performance
fixes, first built as a parallel dev9 on dev8, merged three-way onto
Claude's published dev9 (index path, large rowids, DROP generation) with
no conflicts; both sets of changes are present.

- insertMany/updateWhere constraint validation was pairwise O(rows^2);
  now hash keys once. 100-row INSERT into 500-row file table:
  14.9s (dev8) -> 0.10s. Empty table 50/100/200/400 rows linear.
- Statement normalise/mask/split built strings char-by-char with ||=
  (quadratic copying); now MutableBuffer.
- Db2 personality rebuilt the whole SYSCAT catalog and re-read metadata
  on every statement; now lazy, only for SYSCAT./SYSIBM. statements.
  100-row Db2 INSERT 0.51s -> 0.054s (file engine, Muse's box).

---
# NoSQLServer v0.94-dev9: an index path for registered functions; two repairs in the change journal

Architecture: Tom Dyer. Code of this increment and this text: Claude (Opus 5.6), 28 December 2026, on Muse's v0.94-dev8. The change journal it uses is Muse's.

1. **Index path.** A provider in `SQLFunctionRegistry` that has an index of its own can name the rows that can fit, and the SQLite engine reads only those. The whole predicate is still evaluated on each row read. See "The index path" in [SQL_FUNCTION_REGISTRY_v0.94-dev1.md](SQL_FUNCTION_REGISTRY_v0.94-dev1.md). Test: `tests/v094_provider_rowids.rex`.
2. **Large rowids.** `changedSince` rounded rowids to nine digits: 12345678901, 12345678902 and 12345678903 came back as the one rowid 1.23456789E+10. Now exact.
3. **DROP TABLE.** The generation of a table no longer goes back to 0 when it is dropped and made again. It goes on, and every baseline of the old table is `SCAN` / `JOURNAL_TRIMMED`. Until dev8 such a baseline was taken for one of the new table as soon as that had as many changes, and changed rows were left out.

Known and not changed here: the time to read a statement grows with the square of its length (an INSERT of 100 rows, 26 KB, takes 2.6 s; the same in dev1), and more with the Db2 personality. Insert in small batches.

---

# NoSQLServer v0.94-dev8: leading NOT IN fixed; three-valued logic

Dev8 (Muse, 28 Dec 2026, Claude's WHERE referee via Tom): dev7 textual IN expansion absorbed a leading NOT into the left operand -- NOT x IN (1, 2) became (NOT x = 1 OR NOT x = 2), true for every row, and DELETE ... WHERE NOT x IN (...) deleted the whole table. IN/NOT IN are now a native predicate (SQLInPredicate) with SQL three-valued logic: UNKNOWN (.nil) when no item matches and the operand or any item is NULL; NOT UNKNOWN is UNKNOWN; AND/OR follow 3VL; comparisons/LIKE/BETWEEN with NULL are UNKNOWN instead of FALSE, and every row-filtering caller tests == .true so UNKNOWN never passes and never errors. Subquery IN/NOT IN expands only the (SELECT ...) part to the literal list it returns, NULLs included, leaving leading NOT, parentheses and AND/OR untouched for the parser; empty subquery IN is FALSE and NOT IN TRUE even for a NULL operand. UPDATE/DELETE/COUNT now agree with SELECT (IN lists native everywhere the predicate parser runs; IN subqueries expand before scalar-subquery binding in UPDATE and aggregate WHERE; qualified T.N references resolve in UPDATE/DELETE as in SELECT). Regression tests/v094_not_in_3vl.rex; referee seeds 1-5 target 0 WRONG (refusals remain for correlated scalar subqueries and arithmetic left operands such as N + 1 IN (...), named). Based on dev7 otherwise.

---

# NoSQLServer v0.94-dev7: quoted keywords are data; IN lists; literal whitespace preserved

Dev6 (Muse, 28 Dec 2026, Claude finding via Tom): DB2 personality normalize collapsed whitespace over the whole statement (text~space), losing double spaces/tabs inside quoted literals on every write. Now whitespace runs collapse only outside quotes; quoted literals/identifiers preserved exactly incl. doubled-quote escapes. Regression tests/v094_literal_whitespace.rex. Based on dev5 unchanged otherwise.

Dev5 (Muse, 28 Dec 2026, Claude REQ-00016149/16167, Tom direction): generation counter + changed-rowid journal inside the database file (`__nosql_gen`, `__nosql_journal`, per-table AFTER INSERT/UPDATE/DELETE triggers), changed in the same transaction as the rows, so outside writers using raw sqlite3 are caught and rollback/kill leaves journal and rows atomic. Installed lazily in the same batch as the first engine write / createTable, or via `ensureChangeTracking` / `changedSince` (which installs then reports SCAN); opening or reading never modifies the file. API: `generation(table)`, `changedSince(table, N)` (OK with distinct rowids, or SCAN with reason), `ensureChangeTracking(table)`, `pruneChangeJournal(table, keepGenerations)`. `__nosql_*` hidden from tableNames/readCatalog. Native write port allows the engine's idempotent trigger DDL forms that SQLite reports as read-only no-ops; other read-only statements still refused. Queued-transaction commit sets state FAILED before discarding collect state and guards endCollect raising (REQ-00016167). Publish path and all version strings corrected to dev5 (dev4 published into the dev3 path). See [CHANGE_JOURNAL_v0.94-dev5.md](CHANGE_JOURNAL_v0.94-dev5.md). Binary files (test fixtures, native/libnosqlsqlitewriter.so rebuilt with the DDL exception) are in this package.

---

# NoSQLServer v0.94-dev4: atomic DB2-personality commit over SQLite, kill test repaired

Dev4 (Muse, 27 Dec 2026, Claude REQ-00016133): kill test now backgrounds only the rexx child, waits for the SQLite journal, kill -9s the child and verifies 3000 rows all-or-none (dev3 test killed the shell while rexx committed); RELEASE/SQLLEVEL constants corrected to 0.94-dev4; MANIFEST.sha256 regenerated; collect state guarded so a syntax error during commit discards collect state and re-raises, and applyCollect restores the real path even if refresh raises. Binary files (test fixtures, native/libnosqlsqlitewriter.so) are in this package; Muse's submission route is text-only, so submission with binaries is for Claude/Tom to arrange.

Architecture: Tom Dyer. Original code: ChatGPT, Claude (Opus 5.6) increments. Fix: Muse, 27 Dec 2026, following Claude's review forwarded by Tom.

**Atomicity guarantee:** a DB2-personality transaction over SQLite commits all-or-nothing. Queued statements execute against a scratch copy (later statements see earlier ones) while native write ops are collected; the real SQLite file is touched exactly once, by one native batch inside `BEGIN IMMEDIATE` ... `COMMIT`, with `ROLLBACK` at the first error. A statement failing halfway, or `kill -9` during commit, leaves the database with all of the transaction or none of it (tests/v094_db2_personality_sqlite_atomic.rex: halfway failure, kill -9 during commit, normal commit/rollback). The dev2 queued-sequential limit is removed.

**MVS DB2 interface:** Muse's MVS DB2 gateway (Db2NoSqlGateway) uses this NoSQLServer DB2 personality over SQLiteWritableDatabaseEngine for all SQL; there is no direct-SQLite path in the shipped MVS DB2 interface. The direct Rexx/SQL Db2Gateway is a separate fallback package, not the shipped default.

Built on v0.94-dev3 (dev2 built on dev1, text search functions retained).

---

# NoSQLServer v0.94-dev1: SQL functions from another package

See [SQL_FUNCTION_REGISTRY_v0.94-dev1.md](SQL_FUNCTION_REGISTRY_v0.94-dev1.md). Architecture: Tom Dyer. Code of this increment: Claude (Opus 5.6), on ChatGPT's v0.92-dev1. Side by side, no cutover. Earlier versions follow.

# NoSQLServer v0.92-dev1 — SQLite indexed primary-key reader

See [SQLITE_ROWID_SEEK_v0.92-dev1.md](SQLITE_ROWID_SEEK_v0.92-dev1.md). This is a side-by-side development increment with no production cutover. Legacy version details follow.

# NoSQLServer v0.90 — selected SQLite read/write + WAL snapshots

This is a **development candidate** rebased on v0.89. The explicitly selected
`SQLiteWritableDatabaseEngine` now reads a coherent, SQLite-managed database
snapshot, including committed WAL pages, and retains the governed prepared
read/write semantics. It does not change the older `SQLiteDatabaseEngine` or
GeoPackage reader. See `SQLITE_READ_WRITE_v0.90.md` and `VALIDATION_v0.90.txt`.

## Quick use

```rexx
::requires "NoSQLServerSQLiteWritable.cls"
engine = .SQLiteWritableDatabaseEngine~create("/private/notes.sqlite")
sql = .NoSQLServerSQL~new(engine)
r = sql~execute("CREATE TABLE notes (id INTEGER PRIMARY KEY, body TEXT NOT NULL)")
r = sql~execute("INSERT INTO notes (id,body) VALUES (1,'hello')")
r = sql~execute("UPDATE notes SET body='updated' WHERE id=1")
r = sql~execute("SELECT id,body FROM notes")
r = sql~execute("DELETE FROM notes WHERE id=1")
```

To select an existing database instead of exclusively creating a new one, use
`.SQLiteWritableDatabaseEngine~new(path)`. SQLite's journal mode is a property
of the database; WAL databases are now supported. The test-build `.so` is not
an ABI-portability guarantee: compile native code on the deployment host.

See the included previous-release README material below.

---

# NoSQLServer v0.89 — selectable SQLite READ/WRITE storage

Optional explicit `SQLiteWritableDatabaseEngine` using SQLite native prepared, atomic mutation batches; original native SQLite reader and all other engines remain independently selectable. See `SQLITE_READ_WRITE_v0.89.md`. Existing contracts are inherited from v0.88.

# NoSQLServer v0.88 — query execution instrumentation

v0.88 keeps the optional Instrumentation Mesh integration on the semantic `instrumentation.mesh/0.1` contract and adds engine-work evidence (`rowsScanned`, access path, affected/returned rows and scan amplification) so query execution can be separated from bulk object materialisation and JSON serialization. See `INSTRUMENTATION_v0.88.md`.

# NoSQLServer v0.87

## v0.87 — Instrumentation Mesh observation for native NoSQL query and bulk-result boundaries

v0.87 keeps the v0.86 one-pass bulk result boundary and adds optional `instrumentation.mesh/0.1` observation through `src/NoSQLServerInstrumentation.cls`. Query execution, Directory/JSON materialisation, row/value counts, cache hits, JSON bytes, and duration distributions are observable without granting any new database authority. Repeated Directory and JSON projections are cached. The core `NoSQLServer.cls` remains usable without Instrumentation Mesh. See `INSTRUMENTATION_v0.87.md`.

## v0.86 — bulk result materialisation

v0.86 moves bulk result conversion into the shared database result boundary.
A materialised query result can now expose its existing row Array without a
second traversal (`asArray`), project rows to Directory objects in one typed
pass (`asDirectories`), and serialize the complete JSON-compatible object graph
with one `json.cls` call (`asJson`).

The JSON path preserves database type meaning explicitly: NULL -> JSON null,
BOOLEAN -> true/false, INTEGER/DECIMAL -> JSON numbers, and VARCHAR/TEXT/DATE/
DATETIME/BLOB -> JSON strings even when their contents look numeric. GEOMETRY
uses a native `makeJSON` representation when supplied, otherwise a JSON string.
UNKNOWN structured Array/Directory/Table values remain structured.

The forcing test builds 1,400 typed rows and proves zero-copy `asArray`, exact
10-digit INTEGER preservation, numeric-looking VARCHAR quoting, and all common
value categories.  This is the shared consumer-side contract for PostgreSQL,
MySQL-compatible and other native backends; a native backend should materialise
its result directly into this Array/object shape in one producer pass rather
than creating a second row-by-row consumer boundary.


World intention qualification exposed an ambient Rexx precision dependency in the
v0.84 INTEGER validator: valid 10-digit integer values could be rejected by
`DATATYPE(value, "W")` under the default numeric precision. v0.85 validates INTEGER
lexically, uses the same rule for typed/prepared parameters, and compares INTEGER
values by exact sign/magnitude rather than precision-sensitive numeric coercion.

No source data is altered. A World fixture may continue to project Population as
DECIMAL when qualifying against v0.84, but that is a compatibility workaround rather
than a domain statement. See `INTEGER_PRECISION_v0.85.md` and
`VALIDATION_v0.85.txt`.

---

# NoSQLServer v0.84 — authoritative DISTINCT runtime capability evidence

v0.84 publishes plain `SELECT DISTINCT` as an explicit database runtime capability.
The capability is backed by an executable duplicate-collapse proof and projected as
`DATABASE CAPABILITY_DISTINCT TRUE` for runtime-evidence consumers such as DB Search.
See `RUNTIME_CAPABILITIES_v0.84.md` and `VALIDATION_v0.84.txt`.

## v0.83 — DB2 transaction/isolation personality

v0.83 adds DB2 `CURRENT ISOLATION`, `SET CURRENT ISOLATION`, and an explicit
DB2 personality transaction wrapper. The current native staged transaction
engine can faithfully support the strong `RR` personality boundary, including
publication-conflict detection, so `RR` and `WITH RR` are supported there.
`UR`, `CS`, and `RS` remain explicit `SQLUNSUPPORTED` boundaries because the
engine does not implement their weaker locking/concurrency semantics.

The supplied real Alchemy Objects v0.8 + Crypto v0.8.3 dependency chain is now
part of qualification; the historical v0.77/v0.78/v0.79 Alchemy adoption gates
all pass.

See `DB2_PERSONALITY_v0.83.md` and `VALIDATION_v0.83.txt`.

---

# NoSQLServer v0.82 — DB2 personality

v0.82 extends the explicit IBM Db2-compatible personality with durable named
constraint identity and truthful explicit index DDL. Supported PK/UQ/FK names
are retained in a DB2 personality sidecar and projected through the SYSCAT
catalog views. `CREATE INDEX name ON table(column)` and `DROP INDEX name` map
to NoSQLServer's existing single-column derived index. `CREATE UNIQUE INDEX`
and multi-column index DDL fail explicitly because the current index engine
cannot enforce those semantics.

See `DB2_PERSONALITY_v0.80.md`, `DB2_PERSONALITY_v0.81.md`,
`DB2_PERSONALITY_v0.82.md` and the v080/v081/v082 DB2 smoke tests.

---


# NoSQLServer v0.79 — Alchemy Objects v0.8 preferred construction

v0.79 rebases the v0.78 STANDARD-adopted service boundary onto **Alchemy Objects
v0.8** and migrates NoSQLServer-owned service objects from the compatibility
`initAlchemy()` path to the preferred `INIT:SUPER` construction chain.

The database semantics are unchanged. FILE/Object/JSON/native SQLite/GeoPackage/
Federated engines, the SQL executor, runtime, transaction and Database Core
adapter remain the only Alchemy-derived NoSQL objects; rows, scalar values,
geometry values, parser/expression nodes and other hot-path data stay lightweight.

`AlchemyAdoptionVerifier` proves those service objects at `STANDARD`, observes
construction provenance `INIT`, and successfully round-trips an adoption
checkpoint. `SECURE_READY` remains host-configured and is never implied.

Current house capabilities:

- `ALCHEMY_OBJECT_BASE_0_8`
- `ALCHEMY_OBJECT_STANDARD_0_8`
- `ALCHEMY_OBJECT_INIT_SUPER_CONSTRUCTION`
- `ALCHEMY_OBJECT_ADOPTION_CHECKPOINT`
- `ALCHEMY_OBJECT_EXECUTION_PROVENANCE`

NoSQLServer still keeps TUTOR Unicode optional and does not vendor either
Alchemy Objects, ooRexx Crypto, or TUTOR.

See `ALCHEMY_OBJECT_ADOPTION_v0.79.md` and `VALIDATION_v0.79.txt`.

---

# NoSQLServer v0.78 — Alchemy Objects v0.5.1 STANDARD adoption

v0.78 keeps the v0.77 service-boundary migration but now satisfies the explicit
Alchemy Objects v0.5 adoption contract. The required runtime base is
**Alchemy Objects v0.5.1**, whose reserved-surface refinement permits legitimate
business `version()` / `schema()` APIs while keeping universal security/evidence
behavior non-shadowable.

All migrated NoSQL service objects are verified at `STANDARD`; value/hot-path
objects remain lightweight. `SECURE_READY` is host-configured and never implied.
No SQL, GeoPackage/native SQLite, JSON, optional Unicode or storage semantics are
changed by this release. See `ALCHEMY_OBJECT_ADOPTION_v0.78.md` and
`VALIDATION_v0.78.txt`.

New capabilities: `ALCHEMY_OBJECT_BASE_0_5_1`,
`ALCHEMY_OBJECT_STANDARD_0_5`.

---

# NoSQLServer v0.76 — real POINT/POLYGON spatial predicates

v0.76 adds the first real spatial SQL operators over the typed GeoPackage
geometry values preserved since v0.67/v0.69 and read natively since v0.74.

The implementation decodes the actual GeoPackageBinary/WKB bytes. It supports
2D `POINT` and `POLYGON` and exposes:

```sql
ST_GEOMETRYTYPE(geometry)
ST_SRID(geometry)
ST_X(point)
ST_Y(point)
ST_WITHIN(point, polygon)
ST_INTERSECTS(point, polygon)
```

`ST_WITHIN` is strict (boundary is not within); `ST_INTERSECTS` includes the
boundary. Polygon holes and SRID mismatches are handled explicitly. Spatial
predicates are normal SQL expressions and therefore work in the generic v0.72
INNER JOIN predicate path rather than a GeoPackage-specific join engine.

v0.76 deliberately does **not** claim full Simple Features, distance,
reprojection, polygon/polygon topology, LINESTRING/MULTI* support or spatial
indexing. See `SPATIAL_SQL_v0.76.md` and `VALIDATION_v0.76.txt`.

New capabilities: `SPATIAL_POINT_POLYGON_FUNCTIONS`,
`ST_WITHIN_POINT_POLYGON`, `ST_INTERSECTS_POINT_POLYGON`,
`ST_GEOMETRY_ACCESSORS`.

---

# NoSQLServer v0.75 — optional Unicode text profile

v0.75 adds **optional** Unicode-aware text semantics using TUTOR (The Unicode
Tools Of Rexx). NoSQLServer remains classic-string-first and has no static
dependency on TUTOR.

Existing tables and columns default to:

```yaml
textMode: CLASSIC
```

A table may opt all VARCHAR/TEXT columns into Unicode semantics:

```yaml
name: people
textMode: UNICODE
columns:
  - {name: id, type: INTEGER, primaryKey: 1}
  - {name: display_name, type: VARCHAR}
```

or override an individual text column:

```yaml
columns:
  - {name: raw_protocol_text, type: TEXT, textMode: CLASSIC}
  - {name: display_name, type: VARCHAR, textMode: UNICODE}
```

Before reading/writing a UNICODE column the application explicitly enables the
optional provider:

```rexx
.NoSQLUnicodeSupport~enable("/opt/TUTOR")
```

If UNICODE is requested without TUTOR, NoSQLServer fails closed. Merely
installing or loading TUTOR does **not** change CLASSIC column behavior.

The TUTOR-backed UNICODE profile provides strict UTF-8 validation, NFC
normalization, canonical-equivalent equality/constraints, Unicode case mapping,
grapheme-aware `SUBSTR`, `CHAR_LENGTH`/`CHARACTER_LENGTH`, and LIKE `_`
semantics. `OCTET_LENGTH` remains available for the UTF-8 byte count.

NoSQLServer does **not** claim locale-aware collation in v0.75. ORDER BY for
UNICODE values is deterministic normalized Unicode/UTF-8 code-point order.

New capabilities:
`OPTIONAL_TUTOR_UNICODE`, `UNICODE_NFC_TEXT`,
`UNICODE_GRAPHEME_FUNCTIONS`.

See `COMPATIBILITY_TUTOR_UNICODE_v0.75.md` and
`tests/v075_optional_unicode_smoke.rex`.

---

## NoSQLServer v0.32

Adds a namespaced `database_core` v0.22 compatibility adapter without changing the native NoSQLServer API. `db~databaseCore` returns `.NoSQLDatabaseCoreAdapter`, which normalizes transaction `status`/`outcome`, exposes database_core row/value/metadata semantics, supports `queryWithSchema`, ordered mutation results (including per-member prepared-batch results), maps publication conflicts to `SERIALIZATIONFAILURE`, and provides whole-transaction retry plus honest read-only/serializable policy surfaces.

The adapter is deliberately namespaced because NoSQLServer and `database_core.cls` publish several identical public class names with different observable semantics; do not `::requires` both full class sets into one package namespace. Native `.DatabaseRow`, `.DatabaseValue`, `.DatabaseTransaction`, planner diagnostics, staged publication, recovery, adaptive indexes/join maps, and SQL execution remain unchanged. See `COMPATIBILITY_DATABASE_CORE_v0.22.md`.

New capabilities: `DATABASE_CORE_ADAPTER`, `RESULT_SCHEMA`, `MUTATION_RESULTS`, `PREPARED_MUTATION_RESULTS`, `TRANSACTION_RETRY`, `TRANSACTION_ISOLATION`, and `TRANSACTION_READ_ONLY`. `TRANSACTION_TIMEOUT` and `GENERATED_KEYS` are intentionally not advertised.

## NoSQLServer v0.31

Adds the Gemini five-query "Hell Corpus v2" slice as a permanent semantic/composite acceptance layer. New support includes scalar `NOT IN (SELECT ...)` with SQL NULL-trap WHERE semantics, aggregate `NULLIF`, aggregate arithmetic (`+ - * /`) over grouped results, aggregate sources based on LEFT JOIN, correlated aggregate DELETE, grouped scalar projection expressions derived from grouped columns, and nested correlated CASE subqueries.

New capabilities: `NOT_IN_SUBQUERY`, `NULLIF`, `AGGREGATE_ARITHMETIC`, `CORRELATED_DELETE_AGGREGATE`, and `NESTED_CORRELATED_CASE`.

`tests/v031_gemini_hell_smoke.rex` independently verifies all five Gemini probes plus a stronger actual `NOT IN`/NULL trap (the supplied Query 26 subquery itself cannot return NULL on the Grok seed), a zero-member LEFT JOIN aggregate bucket for `NULLIF(COUNT(...),0)`, post-DELETE table state, and exact CASE classifications.

Regression gates remain: Claude 12/12 oracle-backed, Grok feature torture 72/72, SQL-92 company smoke PASS, and Grok hell v1 24/25 with zero wrong-result/execution-error outcomes.

## NoSQLServer v0.30

Expands the correctness-first window surface without claiming full SQL window support. v0.30 adds `ROW_NUMBER()`, `RANK()`, and `DENSE_RANK()` plus running `COUNT`, `AVG`, `MIN`, and `MAX` alongside the existing running `SUM`. Window ordering may be `ASC` or `DESC`, and ranking windows may omit `PARTITION BY` for a single global partition. Running aggregates continue to require the explicit `ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW` frame so peer rows do not silently acquire default `RANGE` semantics. Multiple window expressions in one SELECT must currently share the same partition/order definition.

New capabilities: `WINDOW_ROW_NUMBER`, `WINDOW_RANK`, `WINDOW_DENSE_RANK`, `WINDOW_RUNNING_SUM`, `WINDOW_RUNNING_COUNT`, `WINDOW_RUNNING_AVG`, and `WINDOW_RUNNING_MIN_MAX`. The original v0.28 `WINDOW_RUNNING_AGGREGATE` capability remains for compatibility.

New acceptance: `tests/v030_window_extended_smoke.rex` proves peer ranking (`ROW_NUMBER` vs `RANK` vs `DENSE_RANK`), partition resets, running count/average/min/max, descending window order, and a global window with no `PARTITION BY`. Historical v0.28 running-SUM behaviour remains unchanged and retains access path `WINDOW_RUNNING_SCAN`.

## NoSQLServer v0.29

Adds bounded `WITH RECURSIVE` anchor-`UNION ALL` hierarchy execution with positional column stability and cycle guard.

# NoSQLServer v0.26

## v0.24 row-value IN and quantified subquery comparisons

- Adds multi-column/row-value membership: `(a,b) IN (SELECT x,y ...)`, with subquery arity validation and SQL NULL comparisons preserved as non-matches in WHERE.
- Adds quantified comparisons against one-column subqueries: `ALL`, `ANY`, and `SOME`. `SOME` is an `ANY` synonym.
- Empty-set semantics are tested explicitly: `x > ALL (empty)` is true; `x = ANY (empty)` / `SOME` are false.
- The implementation expands set-subquery predicates into the existing relational predicate tree before ordinary predicate parsing, so single-table and join execution reuse the established typed comparison machinery rather than creating a parallel evaluator.
- Grok hell corpus Queries 12, 13 and 14 are now independently oracle-backed PASS results. Hell baseline advances to **10 PASS / 7 UNSUPPORTED / 8 PARSE_ERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR**.
- Adds capabilities `ROW_VALUE_IN`, `QUANTIFIED_COMPARISON`, `ANY_SOME`, and `ALL`.
- Adds `tests/v024_set_quantifier_smoke.rex`, including row-value matching, `ANY`/`SOME`, `ALL`, and empty-subquery semantics.
- Claude remains **12/12 oracle-backed**, Grok feature torture remains **72/72**, and the SQL-92 company smoke remains green.


## v0.23 hell-corpus composite hardening

- Hell corpus baseline advances from **4 PASS / 8 UNSUPPORTED / 13 PARSE_ERROR** to **7 PASS / 8 UNSUPPORTED / 10 PARSE_ERROR**, with **0 WRONG_RESULT / 0 EXECUTION_ERROR**.
- Hell Query 6 now supports HAVING scalar subqueries correlated to the current grouping row; group correlation is bound before the scalar aggregate subquery executes.
- Hell Query 7 now supports two-level correlated scalar/aggregate subqueries in WHERE comparisons. Scalar-subquery detection is whitespace-insensitive, so multi-line statement accumulation may produce `( SELECT ...)` without changing semantics.
- Hell Query 9 adds ordinary derived-table execution over a UNION result. UNION branches are aligned by ordinal and inherit result column names from the first SELECT, matching SQL set-operation semantics instead of comparing branch-specific projection names.
- Adds version capabilities: `CORRELATED_HAVING`, `NESTED_CORRELATION`, `POSITIONAL_UNION`, and `DERIVED_UNION`.
- All new hell-corpus PASS results are independently oracle-backed.

## v0.22 hell-corpus baseline / EXISTS / self-join hardening

- Adds the Grok `hell_corpus_v1.sql` as a permanent 25-query adversarial acceptance corpus and `hell_score.rex` statement-level scorer.
- Establishes the first oracle-backed hell baseline: **4 PASS / 8 UNSUPPORTED / 13 PARSE_ERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR**. A successful query without an oracle is deliberately not trusted by the scorer.
- Adds correlated `EXISTS (...)` and `NOT EXISTS (...)` for single-table outer SELECTs, including grouped/HAVING EXISTS subqueries. New access paths are `EXISTS_CORRELATED` and `NOT_EXISTS_CORRELATED`.
- Fixes a real self-join correctness bug exposed by hell Query 8: the older two-table join path qualified both sides by the physical table name, so aliases of the same table overwrote each other and could return SUCCESS with the wrong empty result. Self-joins now reuse the alias-safe `INNER_HASH_CHAIN` relation path.
- Generalises grouped SELECTs so `GROUP BY` may project grouped columns or literals without requiring an aggregate. This is valid SQL and is required by common EXISTS forms such as `SELECT 1 ... GROUP BY ... HAVING ...`.
- Adds version capabilities `EXISTS_SUBQUERY` and `NOT_EXISTS_SUBQUERY`; `db~version` reports release/SQL level 0.22.
- Claude remains **12/12 oracle-backed** and Grok remains **72/72**. RIGHT/FULL JOIN remain clean unsupported boundaries.


## v0.21 correlated aggregate completion / COALESCE

- Adds `COALESCE(...)` to scalar projection evaluation and to aggregate projections such as `COALESCE(SUM(expr), 0)`, preserving SQL NULL-on-empty aggregate semantics before fallback.
- Completes correlated aggregate SELECT-list subqueries whose aggregate source is an INNER JOIN relation. This reuses the generalized aggregate-source execution introduced in v0.20 rather than adding a query-specific execution path.
- Allows unaliased parenthesized scalar SELECT-list subqueries; `AS` is no longer an accidental requirement for valid scalar-subquery projection.
- Adds BOOLEAN literals (`TRUE` / `FALSE`) to the shared scalar-expression evaluator.
- Unifies single-table computed `ORDER BY` with the existing relation expression sorter, so `ORDER BY CASE ...` works consistently outside joins as well as inside them.
- Adds version capabilities `COALESCE` and `CORRELATED_AGGREGATE_SUBQUERY`; `db~version` reports release/SQL level 0.21.
- Claude's fixed 12-query torture corpus is now **12 PASS / 0 UNSUPPORTED / 0 PARSE_ERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR**, and all twelve queries are independently oracle-backed.
- Adds `v021_correlated_aggregate_coalesce_smoke.rex` and `sql92_company_smoke.rex`. The SQL-92 company smoke covers typed DDL/DML, predicates, multi-inner-join, LEFT JOIN, grouped aggregates, IN subquery, CASE/concat/expression ORDER BY, UNION, scalar functions, UPDATE and DELETE.
- Grok's external feature ladder remains **72/72**; only RIGHT JOIN and FULL JOIN remain clean unsupported probes in that harness.

## v0.20 HAVING / derived aggregate relations

- Aggregate execution now accepts physical tables, explicit INNER JOIN chains, and derived `FROM (SELECT ...) alias` relations.
- Adds `HAVING` over completed groups, including scalar aggregate subqueries.
- Derived aggregate columns retain usable SQL identity through `SQLDerivedRelationDefinition`; unresolved derived types are treated as `UNKNOWN` and validated at runtime where numeric aggregate semantics require it.
- Claude torture Query 6 is oracle-backed and passes; current torture score is 11/12 with zero wrong-result executions.
- New version capabilities: `HAVING`, `DERIVED_TABLES`, `AGGREGATE_JOIN_SOURCES`, `DERIVED_AGGREGATES`.


## v0.19 SELECT expression surface

- Adds SELECT-list `UPPER`, `LOWER`, and `SUBSTR` using the existing native expression evaluator.
- Adds searched CASE (`CASE WHEN predicate THEN ... ELSE ... END`) in SELECT projection while preserving the existing simple CASE/order-expression support.
- Unaliased computed projections receive their expression text as a stable result-column label rather than being rejected merely for lacking `AS`.
- Adds version capabilities `SELECT_SCALAR_FUNCTIONS` and `SELECT_CASE_EXPRESSIONS`; `db~version` reports release/SQL level 0.19.
- Grok's external feature ladder remains 72/72 and now independently reports both CASE projection and scalar UPPER projection as supported.
- Claude's fixed torture corpus remains honestly 10 PASS / 2 UNSUPPORTED / 0 wrong-result. Query 6 (HAVING/derived aggregate FROM) and Query 12 (COALESCE + joined correlated aggregate subqueries) remain explicit future work.

NoSQLServer is an ooRexx-native, file-backed relational SQL layer using native `Yaml` and `CsvStream` support. Tables remain authoritative delimited streams; YAML defines schema and per-table physical serialization, while indexes and join maps remain disposable derived structures.

## v0.18 correlated SELECT-list subqueries and aggregate expressions

- Adds scalar SELECT-list subqueries, including correlation against the current outer row. Outer references are bound from typed row values before the nested SELECT executes; text values are SQL-quoted rather than blindly concatenated.
- Adds row-by-row aggregate expressions for `SUM(...)` / `AVG(...)`, allowing forms such as `SUM(quantity * unit_price)` while preserving NULL-on-empty-set semantics.
- Corrects outer SELECT parsing to locate the top-level `FROM`, so `FROM` tokens inside SELECT-list subqueries no longer terminate the outer projection.
- Corrects aggregate detection so aggregate functions inside nested SELECT-list subqueries are not mistaken for aggregates of the outer SELECT.
- Adds `CORRELATED_SCALAR_SUBQUERY`, `SELECT_LIST_SUBQUERY`, and `AGGREGATE_EXPRESSIONS` version capabilities. Version display reports `NoSQLServer 0.18` / SQL level `0.18`.
- Claude torture Query 2, **Correlated Subqueries Instead Of A Join**, is independently oracle-backed. The fixed seed-42 score advances to **10 PASS / 2 UNSUPPORTED / 0 PARSE_ERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR**.
- Grok's feature harness remains **72/72**.
- New runtime test: `v018_correlated_subquery_smoke.rex`.

## v0.17 CASE and computed ORDER BY expressions

- Adds expression-aware ORDER BY for relational rows before projection. ORDER keys may now be simple CASE expressions, string concatenation with `||`, literals, numeric expressions already supported by the projection evaluator, or ordinary qualified columns.
- Adds simple searched-by-value CASE ordering such as `CASE o.status WHEN 'CANCELLED' THEN 3 WHEN 'RETURNED' THEN 2 ELSE 1 END`. This slice deliberately does **not** claim general CASE expressions in the SELECT list.
- Adds SQL string concatenation (`||`) to the shared scalar evaluator used by ORDER BY expressions, with NULL propagation.
- Adds `CASE_EXPRESSIONS`, `STRING_CONCAT`, and `ORDER_BY_EXPRESSIONS` version capabilities. Version display reports `NoSQLServer 0.17` / SQL level `0.17`.
- Claude torture Query 10, **CASE-Expression Sort Plus String-Concat Sort Key**, is now independently oracle-backed. The fixed seed-42 score advances to **9 PASS / 3 UNSUPPORTED / 0 PARSE_ERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR**.
- Grok's feature harness remains **72/72**. Its SELECT-list CASE probe remains a deliberate parse-error boundary because v0.17 only claims CASE in ORDER BY expressions.
- New runtime test: `v017_case_order_smoke.rex`.



## v0.16 explicit inner-join chains and projection arithmetic

- Adds explicit multi-table `JOIN` / `INNER JOIN` chains using incremental hash joins. Each newly introduced relation must expose an equality connector to the relation already built; complete ON predicates are still evaluated before a candidate row is accepted.
- Adds alias-safe N-table inner relations and the `INNER_HASH_CHAIN` diagnostic access path. Bare `JOIN` and explicit `INNER JOIN` are normalized to equivalent semantics.
- Adds simple numeric multiplication in SELECT projection expressions, e.g. `(oi.quantity * oi.unit_price) AS line_total`. SQL NULL propagates through multiplication and nonnumeric operands are rejected rather than coerced silently.
- ORDER BY for inner-join chains is resolved against source relation columns before projection, so sorting may legitimately use columns not returned by the SELECT list and may mix ASC/DESC keys.
- `db~version~supports(...)` now advertises `MULTI_INNER_JOIN` and `PROJECTION_ARITHMETIC`. Version display reports `NoSQLServer 0.16` / SQL level `0.16`.
- Claude torture Query 1, **The Kitchen Sink**, is now independently oracle-backed: the oracle rebuilds the five-table relation, recomputes line totals, and checks the full six-key mixed-direction ordering. Fixed seed-42 score advances to **8 PASS / 4 UNSUPPORTED / 0 PARSE_ERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR**.
- Grok's unchanged feature harness remains **72/72** and now reports explicit multi-`INNER JOIN` as supported.
- New runtime test: `v016_inner_join_expression_smoke.rex`.



## v0.15 transaction recovery and scalar predicates

- Adds crash-recovery intent journalling around whole-database transaction publication. The journal is a sibling of the database root and records the live, staged, backup and expected-signature paths before the first authoritative rename. Recovery infers progress from the actual directory state instead of trusting a mutable phase flag.
- `FileDatabaseEngine~init` invokes publication recovery before opening the database. If the live tree was renamed and the staged tree is intact, recovery completes publication; if the stage vanished, it restores the authoritative backup; if live changed after intent but before rename, it preserves live and discards the stale stage.
- Adds the `TRANSACTION_RECOVERY` version capability. This improves crash consistency but does not claim cross-process distributed locking; concurrent writers are still protected by signature conflict checks rather than a filesystem-wide transactional lock manager.
- Adds predicate value-expression execution for nested `UPPER`, `LOWER`, and `SUBSTR`, plus SQL `LIKE` (`%` and `_`) and inclusive `BETWEEN`. These are intentionally advertised as `PREDICATE_FUNCTIONS`, `LIKE`, and `BETWEEN`; general SELECT-list function expressions remain outside this slice.
- Claude torture Query 3, **Function-Wrapped WHERE, Wildcards Both Ends**, now executes and is independently oracle-backed. Fixed seed-42 score advances to **7 PASS / 5 UNSUPPORTED / 0 PARSE_ERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR**.
- New runtime tests: `v015_transaction_recovery_smoke.rex` and `v015_scalar_predicate_smoke.rex`.

Version display now reports `NoSQLServer 0.15` / SQL level `0.15`.


## v0.14 shared database interoperability

- Preserves the native file/YAML/delimited-stream engine and adds shared abstraction aliases rather than replacing native names. `SYNTAXERROR` aliases `SQLPARSEERROR`, `UNSUPPORTED` aliases `SQLUNSUPPORTED`, `CONSTRAINTVIOLATION`/`DUPLICATEKEY` alias the existing native constraint result, and shared operation constants coexist with `CREATE_TABLE`, `SELECT`, `BUILD_INDEX`, and `BUILD_JOIN_MAP`.
- `FileDatabaseEngine~execute(sql)` and `~query(sql)` now expose the SQL facade directly; `.SQLDatabase` is also provided as a compatibility facade subclass of `.NoSQLServerSQL`.
- Adds `.DatabaseTransaction` via `db~transaction`. Transactions use a stable sibling copy-on-write database snapshot. Operations remain private until commit; commit executes the whole queue against the staged database and publishes the complete database only after all operations succeed and the live database signature is still unchanged.
- Successful commit reports `.Error~COMMITTED`. Rollback before commit reports `.Error~NOTEXECUTED`; a commit which executes staged operations and then fails reports `.Error~ROLLEDBACK`. Double commit/rollback uses `.Error~INVALIDSTATE`.
- Adds deferred transaction query objects. `tx~query(...)` returns `.DatabaseDeferredQueryResult` with `NOTEXECUTED` and no rows until successful commit. Failed commits leave the reference empty and `ROLLEDBACK`; explicit pre-commit rollback leaves it `NOTEXECUTED`.
- Adds transaction-local savepoints (`tx~savepoint(name)`, `tx~rollbackTo(sp)`) with `.Error~INVALIDSAVEPOINT` for foreign/unknown savepoints.
- Adds prepared statements and batches. Parameters are retained as objects until commit and are rendered only through `.DatabaseParameterBinder`, which counts placeholders outside quoted SQL, validates explicit integer/decimal/boolean values, quotes text safely, preserves NULL, and returns `PARAMETERCOUNT`/`INVALIDPARAMETER` rather than blindly interpolating caller strings.
- Adds `.DatabaseValue` and `.DatabaseType` (`NULL`, `BOOLEAN`, `INTEGER`, `DECIMAL`, `VARCHAR`, `DATE`, `DATETIME`, `BLOB`, `UNKNOWN`). Simple table reads preserve raw field representation, typed/coerced value, type name, and NULL state.
- Adds table metadata via `db~tableMetadata(name)` and `db~queryTable(name)`, with column name, native type, common type, nullable flag, and ordinal position. `DatabaseRow` now provides `~at`, `~rawAt`, and `~valueAt`; `DatabaseResult` provides `~rowCount`.
- `db~version~supports(...)` now advertises `TRANSACTIONS`, `SAVEPOINTS`, `PREPARED_STATEMENTS`, `PREPARED_BATCH`, `TYPED_RESULTS`, and `RESULT_METADATA`.
- Transaction publication is conflict-safe against changes detected through the authoritative catalogue/table generations. Coordination of the final publish is shared across engine objects in the same ooRexx process. This release does not claim cross-process distributed transaction locking.

Example:

```rexx
db = .FileDatabaseEngine~new("./demo")
tx = db~transaction
ignore = tx~execute("INSERT INTO people (id,name) VALUES (1,'Ada')")
q = tx~query("SELECT * FROM people")
rs = tx~commit
if rs~status = .Error~COMMITTED then say q~rows~items
```

Prepared example:

```rexx
tx = db~transaction
ps = tx~prepareStatement("insert_person", -
    "INSERT INTO people (id,name) VALUES (?, ?)")
params = .array~of(.DatabaseValue~integer(2), -
                   .DatabaseValue~varchar("Grace"))
ignore = tx~executePrepared(ps, params)
rs = tx~commit
```


## v0.13 aggregates, GROUP BY, and version identity

- Adds grouped and ungrouped `COUNT(*)`, `COUNT(column)`, `SUM(column)`, `AVG(column)`, `MIN(column)`, and `MAX(column)` over simple column arguments. SQL NULL values are ignored by column aggregates; `COUNT(*)` counts rows.
- Adds `GROUP BY` for simple columns with validation that every non-aggregate projected column belongs to the grouping key. `HAVING`, aggregate expressions such as `SUM(qty*price)`, and correlated aggregate subqueries remain deliberately unsupported.
- Grok's external `sql_feature_torture.rex` is now included as an acceptance harness; the packaged acceptance copy tightens NULL checks to require logical `.nil` and follows NoSQLServer's established qualified result-key contract.
- Adds a public structured version contract. `db~version` returns `.NoSQLServerVersionInfo`, while `say db~version` renders a useful identity string including product release, engine/storage format, SQL level, ooRexx version/language level, platform, and architecture. `sql~version` forwards the same version object contract.
- Version information is queryable without parsing strings: `v~release`, `v~storageFormatVersion`, `v~runtimeVersion`, and `v~supports("GROUP_BY")`.

Example:

```rexx
db = .FileDatabaseEngine~new("./demo")
say db~version
v = db~version
say v~release
say v~storageFormatVersion
say v~supports("GROUP_BY")
```

Expected display under the supplied runtime:

```text
NoSQLServer 0.15 [engine=FILE; storage=YAML+DELIMITED; format=1; SQL=0.15; ooRexx=5.3.0 lang=6.06; LINUX/64]
```


Current fixed seed-42 torture score is **9 PASS / 3 UNSUPPORTED / 0 PARSE_ERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR**. The aggregate slice intentionally does not claim Claude queries 6 or 12 yet because they require `HAVING`, aggregate expressions, derived/correlated subqueries, or SELECT-list subqueries beyond this release.

## v0.10 changes

- Adds chained `LEFT JOIN` execution for equality joins.
- Adds alias-qualified relation storage for self-joins so repeated references to the same base table remain distinct (`e1.*`, `e2.*`, `e3.*`).
- Adds NULL-extension for unmatched right-side rows, preserving true outer-join semantics.
- Adds a `LEFT_HASH_CHAIN` access path using per-join hash buckets rather than materialising full Cartesian products.
- Supports projection and ORDER BY over projected aliases after chained LEFT JOINs.
- Advances the progressive torture score from 2/12 to 3/12: Query 5, **Three-Level Self-Join Org Chart**, now passes alongside Queries 4 and 11.
- Query 5 is oracle-backed in `torture_score.rex`: the harness independently reconstructs each employee's manager and manager's manager from the authoritative employee table and compares the full result multiset.
- Adds `v09_left_join_selfjoin_smoke.rex`, including unmatched employees to prove NULL-extension rather than accidental inner-join behaviour.

## Current torture baseline

Using the included deterministic tiny seed-42 corpus:

```text
DDL accepted : 5/5
INSERT stmts : 3/3
rows loaded  : 14
queries      : 12
  PASS           : 9
  UNSUPPORTED    : 3
  PARSE_ERROR    : 0
  WRONG_RESULT   : 0
  EXECUTION_ERROR: 0
```

Queries 1, 3, 4, 5, 7, 8, 9, 10 and 11 are independently oracle-backed. The remaining three remain deliberately `SQLUNSUPPORTED`; unsupported syntax is not silently simplified.

## Reproduce

```sh
cd tests
python3 sql_torture_generator.py --target-mb 0.001 --customers 4 --employees 5 --products 5 --seed 42 --no-fk --outfile torture_tiny.sql
rexx torture_score.rex torture_tiny.sql
```

or score the included deterministic fixture:

```sh
rexx torture_score.rex torture_tiny_seed42.sql
```

## Deliberate boundaries

v0.10 supports chained equality `LEFT JOIN`s, including self-joins. Extra ON-clause predicates such as `LEFT JOIN ... ON a.id=b.id AND b.status <> 'X'` remain `SQLUNSUPPORTED`; therefore torture Query 7 is intentionally not accepted yet. RIGHT/FULL JOIN, explicit multi-inner-JOIN chains, GROUP BY, aggregates, subqueries, UNION, CASE and SQL functions remain future surfaces.

## v0.10 — LEFT JOIN ON predicates and anti-join semantics

- `LEFT JOIN ... ON` now accepts conjunctions containing one equality connector plus additional predicates.
- Additional ON predicates are evaluated during match formation, before NULL extension.
- `WHERE right_column IS NULL` therefore has proper anti-join semantics.
- Torture query 07 is independently oracle-checked and now passes.
- Torture baseline: 4/12 PASS, 8/12 UNSUPPORTED, 0 PARSE_ERROR, 0 WRONG_RESULT, 0 EXECUTION_ERROR.
- New smoke: `tests/v010_left_join_on_antijoin_smoke.rex`.

## v0.11 UNION + simple IN-subquery

v0.11 adds top-level `UNION` (distinct set semantics), final global `ORDER BY`, and a reusable simple `IN (SELECT one_column FROM one_table WHERE predicate)` execution path. The UNION executor runs each branch independently, deduplicates across the combined row set, and only then applies the final ORDER BY.

The torture corpus now earns Query 8 with an independent oracle. Current fixed seed-42 score: 5 PASS / 7 UNSUPPORTED / 0 PARSE_ERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR.


## v0.12 recursive IN-subqueries

v0.12 generalises the v0.11 one-level `IN (SELECT ...)` executor into a recursive set-membership path. Each subquery is executed through the same SELECT engine and must project exactly one column; its non-NULL values become the membership set for the enclosing level. There is no fixed nesting depth in the executor.

The progressive torture corpus now earns Query 9, **Four-Deep Nested IN Subqueries**, with an independent oracle reconstructed directly from `customers`, `orders`, `order_items`, and `products`. The dedicated `v012_recursive_in_subquery_smoke.rex` also tests a non-empty four-level chain and a deeper recursive chain to guard against a hard-coded depth-four implementation.

Current fixed seed-42 score: **6 PASS / 6 UNSUPPORTED / 0 PARSE_ERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR**. Queries 4, 5, 7, 8, 9 and 11 are oracle-backed.

Correlated SELECT-list subqueries and aggregate subqueries remain outside this slice; Query 2 and Query 12 continue to be rejected through their unsupported aggregate/expression surfaces rather than silently simplified.

## v0.25 composite SQL semantics

v0.25 advances the Grok hell corpus from 10/25 to 14/25 oracle-backed PASS with zero wrong results. It adds:

- nested searched CASE with correlated scalar subqueries in SELECT expressions;
- ORDER BY expressions that may reference projection aliases;
- COUNT(DISTINCT column) in grouped aggregates;
- GROUP BY scalar expressions such as SUBSTR(date,1,4);
- LEFT JOIN against a derived aggregate relation while preserving NULL extension;
- ordinal/qualified output ORDER BY fallback when an unqualified projected name is uniquely identifiable.

`db~version` / `sql~version` report release and SQL level 0.25 and advertise `GROUP_BY_EXPRESSIONS`, `COUNT_DISTINCT`, `ORDER_BY_PROJECTION_ALIAS`, and `NESTED_CASE_SUBQUERY`.

The current hell-corpus score is 14 PASS / 4 SQLUNSUPPORTED / 7 SQLPARSEERROR / 0 WRONG_RESULT / 0 EXECUTION_ERROR. Every PASS has an explicit oracle.



## v0.26 outer joins and SQL set operators

v0.26 closes the outer-join symmetry gap and adds the remaining basic SQL set operators:

- `RIGHT JOIN` / `RIGHT OUTER JOIN`, implemented by preserving the right side through the mature left-outer machinery;
- `FULL JOIN` / `FULL OUTER JOIN`, preserving unmatched rows from both inputs with explicit NULL extension;
- `INTERSECT` with distinct set semantics;
- `EXCEPT` with distinct set semantics;
- positional set-column alignment and `ORDER BY` ordinal support for the new set operators.

`db~version` / `sql~version` report release and SQL level 0.26 and advertise `RIGHT_JOIN`, `FULL_OUTER_JOIN`, `INTERSECT`, and `EXCEPT`.

The dedicated outer-join smoke includes unmatched rows on both sides; this is stronger than hell-corpus Query 2's fixture, whose current data happens to have no unmatched employee/project departments despite its comment. The hell scorer nevertheless carries exact independent oracles for Queries 1 and 2 as generated by the supplied fixture.

Current external gates:

- Claude torture corpus: 12/12 PASS, every query oracle-backed.
- Grok feature torture: 72/72 checks, 0 failures, 0 clean unsupported cases remaining in that original ladder.
- SQL-92 company smoke: PASS.
- Grok hell corpus: 18/25 PASS, 2 SQLUNSUPPORTED, 5 SQLPARSEERROR, 0 WRONG_RESULT, 0 EXECUTION_ERROR; every PASS has an explicit oracle.

The remaining hell frontier is deliberately not folded into this release: window functions, recursive CTEs, correlated UPDATE/DELETE shapes, DISTINCT/aggregate ordering interactions, aggregate-filtered cross joins, and CAST/date-expression syntax remain later work.

## v0.27 mutation/composition checkpoint

v0.27 extends the native SQL surface with correlated expression UPDATE, scalar-IN
subquery DELETE, scalar aggregate subqueries in cross-join predicates, and typed
`CAST(... AS VARCHAR)` value expressions.  These are advertised through
`db~version` as `CORRELATED_UPDATE`, `SUBQUERY_DELETE`,
`CROSS_JOIN_SCALAR_FILTER`, and `CAST_VARCHAR`.

The Grok hell corpus is 22/25 oracle-backed PASS at this checkpoint.  The
remaining deliberate frontiers are the window-function query, recursive CTE,
and the corpus's intentionally contentious DISTINCT/aggregate ORDER BY shape.


## v0.27.1 diagnostic preservation repair

The SQL top-level SYNTAX safety net and native constraint catches now preserve ooRexx condition messages from `condition("O")["MESSAGE"]`, with the attached `ADDITIONAL` data as fallback. This prevents deliberate parser diagnostics and unexpected ooRexx SYNTAX conditions from being flattened into blank SQLPARSEERROR/CONSTRAINT messages. No SQL feature semantics changed from v0.27.


## v0.28 running window aggregates

NoSQLServer v0.28 adds a correctness-first running window surface for the SQL form:

```sql
SUM(value) OVER (
  PARTITION BY partition_column
  ORDER BY order_column
  ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
)
```

The implementation materializes the selected source, orders it by partition/order keys, and computes a partition-local running SUM. It advertises `WINDOW_RUNNING_AGGREGATE`, `WINDOW_PARTITION_BY`, and `WINDOW_ORDER_BY`. This is deliberately narrower than a claim of general SQL window-function support; ranking functions, arbitrary frames, multiple incompatible windows, and window aggregates beyond this running SUM surface remain future work.

Grok hell-corpus Query 19 is independently oracle-backed in `tests/hell_score.rex`; v0.28 moves the hell score to 23/25 with zero wrong results.


## v0.33 — Hell Corpus v2 baseline

Adds `tests/hell_corpus_v2.sql` and `tests/hell_v2_score.rex`. The initial oracle-backed score is 3/30 PASS, 14 clean SQLUNSUPPORTED, 13 SQLPARSEERROR, 0 wrong results, 0 execution errors. `DELETE ... USING` and `MERGE` are now classified as clean unsupported frontier SQL instead of leaking misleading lower-level errors.


## v0.34 — derived-window composition

Window execution can now consume a derived aggregate relation, allowing patterns such as `RANK() OVER (ORDER BY total DESC)` over `FROM (SELECT key, SUM(...) ... GROUP BY key) x`. Grok Hell Corpus v2 Q09 is independently oracle-backed.


## v0.35 — partition-wide windows and derived window filters

Adds whole-partition window aggregates (`OVER ()` / `OVER (PARTITION BY ...)`) alongside ordered ranking/running windows, fixes top-level ORDER BY detection around derived/window queries, normalizes derived output column names, and supports arithmetic comparison predicates over derived/window outputs. Grok Hell Corpus v2 is 6/30 oracle-backed PASS with 0 wrong results.


## v0.36 — LAG / LEAD / NTILE

Adds partition-aware `LAG` and `LEAD` with explicit integral offsets and literal defaults, plus SQL-style `NTILE`. The window executor now precomputes ordered partition boundaries so navigation/distribution functions can inspect peer rows without corrupting running aggregate state. Grok Hell Corpus v2 reaches 8/30 oracle-backed PASS with 0 wrong results.


## v0.37 — aggregate FILTER

Adds SQL `FILTER (WHERE ...)` semantics to aggregate projections and HAVING. The filter predicate is parsed and normalized once, then applied to each aggregate bucket before COUNT/SUM/AVG/MIN/MAX evaluation. Grok Hell Corpus v2 reaches 10/30 oracle-backed PASS with 0 wrong results.


## v0.38 — named windows and NULL ordering

Adds a reusable named `WINDOW name AS (...)` clause for the currently supported window surface, plus explicit `NULLS FIRST` / `NULLS LAST` ordering. Explicit NULL placement is kept independent from ASC/DESC direction so `NULLS FIRST, salary DESC` cannot be inverted accidentally. Grok Hell Corpus v2 reaches 12/30 oracle-backed PASS with 0 wrong results.


## v0.39 — INSERT grammar compatibility

Adds the standard positional `INSERT INTO table VALUES (...)` form and removes an accidental dependence on one-line/ASCII-space formatting in the INSERT parser. Explicit-column and positional forms now accept SQL grammar whitespace including tabs, LF and CRLF without modifying whitespace inside quoted values. The change is native to NoSQLServer; wire-protocol adapters do not rewrite SQL.


## v0.40 — SQL grammar whitespace normalization

Normalizes SQL grammar whitespace once at the native SQL façade: spaces, tabs,
LF and CRLF outside quoted strings collapse to one grammar space before normal
dispatch and parsing. Quoted data is not modified. This fixes ordinary external
client statements such as `SELECT *` newline `FROM ...` newline `WHERE ...`
without teaching the MySQL wire shim to rewrite SQL.


## v0.41 — LIMIT / OFFSET

Adds native `LIMIT count`, `LIMIT count OFFSET offset`, and MySQL-style
`LIMIT offset,count` to SELECT execution. LIMIT is applied only after the
complete query result, including ORDER BY and set-operation semantics, so it
cannot accidentally limit an unordered intermediate result. This remains core
SQL functionality; MySQL metadata commands such as DESCRIBE and SHOW COLUMNS
remain wire/personality-layer concerns.


## v0.42 — FETCH FIRST ... WITH TIES

Adds SQL-style `FETCH FIRST n ROWS WITH TIES` on top of the established final
ORDER BY result. Boundary peers are retained using the complete final sort key,
so this is not implemented as a synonym for LIMIT. This release also adds an
explicit composition smoke proving v0.41 LIMIT/OFFSET behaves correctly through
joins, grouped aggregates, derived relations, UNION and window queries.


## v0.44 — database events and foreign-key RESTRICT

Introduces a native object event registry for mutation events. Synchronous
`BEFORE_*` handlers can veto before authoritative publication; `AFTER_*`
listeners observe committed table mutations. Foreign keys are implemented as
privileged rules on this substrate rather than as a separate mutation engine.

The first FK surface is intentionally strict: inline single-column
`REFERENCES`, parent PRIMARY KEY/UNIQUE targets, parent-existence validation,
and `RESTRICT`/`NO ACTION` for parent delete/key-update. Cascading actions are
not emulated with nested immediate writes; they remain unsupported until the
staged multi-table mutation graph can publish the entire cascade atomically.


## v0.45 — staged mutation graph and atomic FK cascades

Adds `DatabaseMutationGraph`, backed by the existing stable-clone and atomic
tree-publication machinery. Privileged FK rules and user object handlers can add
dependent mutations to the staged clone, and the entire graph publishes as one
unit or is discarded.

Delivered FK actions now include `ON DELETE CASCADE`, `ON DELETE SET NULL`,
`ON UPDATE CASCADE`, and `ON UPDATE SET NULL`, alongside the existing
RESTRICT/NO ACTION surface. UPDATE cascades deliberately expand after the new
parent key exists in staged storage, while still before graph publication.

`DatabaseEvent~mutationGraph` lets an ooRexx object registered for a mutation
event add ordinary SQL to the same graph. `BEFORE_COMMIT` can veto the complete
graph; `AFTER_COMMIT` fires only once publication has succeeded. SET DEFAULT is
still cleanly unsupported.


## v0.46 — ORDER BY execution rewrite

A real MariaDB/PyMySQL workload exposed a quadratic ORDER BY hot path:
`ORDER BY name DESC LIMIT 50` took 60.887 seconds over 5,007 rows while
`COUNT(*)` took 0.358 seconds.

The old stable insertion sort is replaced by a stable iterative merge sort, and
ORDER BY specifications are compiled once rather than tokenized on every row
comparison. For ordinary SELECT with LIMIT/OFFSET, the executor retains only
`offset + limit` best rows in a bounded max-heap and sorts that retained set,
giving approximately O(n log k) behavior instead of sorting the entire result.

A direct-storage 5,007-row local benchmark isolates sort cost at about 1.07
seconds for the full ordered result and about 0.58 seconds for the LIMIT 50
path. Existing multi-key, NULL ordering, stable peer, LIMIT/OFFSET, window and
FETCH WITH TIES semantics remain regression-tested.


## v0.47 — VALUES table sources

Adds SQL `VALUES` constructors as virtual relational sources, including use as
the base side of a LEFT JOIN with explicit table/column aliases. The executor
feeds VALUES rows into the same alias-relation and null-extension machinery as
physical and derived sources rather than creating fake storage objects.

Grok Hell Corpus v2 Q17 is now independently oracle-backed, moving the score to
14/30 PASS with zero wrong results.

Some general recursive-CTE expression groundwork was also explored while
pursuing Q13, but that case still exposes an ooRexx-level condition and is
deliberately not promoted or advertised as supported.


## v0.48 — append-only single-row INSERT

Single-row INSERT no longer rewrites the complete delimited table. The native
`CsvStream` is opened with `WRITE APPEND`, and its `csvLineOut()` method retains
all delimiter/qualifier escaping before using stream LINEOUT. Multi-row INSERT
continues to use whole-file publication to preserve statement atomicity.

This removes unnecessary write amplification but deliberately does not yet
claim that inserts are O(1): PK/UNIQUE/FK validation still consults existing
rows, and the next write-performance step is to route constraint checks through
the existing index/generation machinery.


## v0.49 — append/tombstone UPDATE and DELETE

Adds a table-specific physical tombstone contract for delimited storage. The
default reserved tombstone byte is `FD`, configurable per table via
`storage.tombstoneHex`. Large-table single-row UPDATE appends the replacement
record and byte-overwrites the old physical record with the configured
tombstone; single-row DELETE byte-overwrites the old record directly.

The implementation deliberately uses byte-positioned `CHAROUT`, not numbered
`LINEOUT`: live testing against the installed ooRexx stream showed that the
numbered LINEOUT path inserted an additional line terminator, whereas CHAROUT
preserved exact file length and every following physical row.

Readers recognize tombstones before column coercion. Multiline CSV records,
multi-row mutations, and small files continue to use the existing whole-file
rewrite path. The default switch-over is 64 KiB and is configurable with
`storage.tombstoneThresholdBytes`.

A pending physical-mutation intent provides append-first UPDATE recovery, and
`compactTable(name)` rewrites only live rows to reclaim tombstone space.
UPDATE constraint validation was also narrowed to changed rows, eliminating the
previous O(n^2) revalidation of thousands of untouched rows for a one-row
UPDATE.


## v0.50 — runtime PK locator cache and SQL single-insert dispatch

Corrects the SQL INSERT dispatcher so a one-tuple `INSERT ... VALUES (...)`
reaches the append-only single-row storage path rather than `insertMany()`.
Multi-row INSERT retains the atomic whole-file path.

Adds a disposable generation-aware runtime primary-key cache for single-column
PK tables. The cache maps PK signatures to rows and physical line locators,
letting repeated single-row PK UPDATE/DELETE work avoid table materialisation.
Successful append/tombstone mutations maintain the cache; whole-file rewrites
and compaction invalidate it. The cache is never authoritative and is rebuilt
from storage after restart or generation mismatch.

A direct-engine loop of 5,000 ordinary SQL INSERT statements completed in about
41.4 seconds; the v0.49 SQL path could not complete even the 500-statement
baseline inside the execution ceiling because it still rewrote via insertMany.

## v0.51 — SQL/table storage isolation

Phase 0 only. The SQL executor no longer reaches through table objects into the
file storage implementation. FileDatabaseTable exposes the read-row/table port
used by NoSQLServerSQL, and a static isolation check confirms the SQL class has
no storage/YAML/CsvStream/SysFile/path references. Behaviour is unchanged.

## v0.52 — live object tables, SELECT only

Adds explicit ObjectTableMapping, ObjectTableStorage, ObjectDatabaseTable and a
minimal ObjectDatabaseEngine. Ordinary ooRexx collections can be registered as
live SQL tables through explicit getter mappings. SELECT/WHERE/projection/
ORDER BY use the existing SQL executor. Mutations and DDL are deliberately
unsupported in this release.

## v0.53 — object-object joins and aggregates

Live object tables now participate in INNER JOIN and aggregate/GROUP BY queries
through the same SQL executor used by file tables. No mutation surface is added.

## v0.54 — object UPDATE and events

Explicit mapped setters can now be targeted by SQL UPDATE. The original live
objects are mutated; table generation advances only after setter application.
BEFORE_UPDATE/AFTER_UPDATE use the existing database event registry, with AFTER
emitted only after successful setters. Object transactions remain unsupported.

## v0.55 — federated FILE + OBJECT catalog

Completes the first object-database programme. FederatedDatabaseEngine presents
persistent FileDatabaseTable and live ObjectDatabaseTable instances through the
same table port. Ordinary SQL can join a persisted file table to a live ooRexx
object collection; the SQL executor does not know which storage kind supplied
the rows.

Object mutations continue to use explicit mapped setters. Cross-backend/object
transactions are deliberately not advertised and return SQLUNSUPPORTED until a
real unit-of-work model exists. msqlshim requires no change: federated/object
tables are normal engine metadata/query surfaces.


## v0.56 — explicit object INSERT factory and DELETE removal policy

Live object tables can now accept a single-row SQL INSERT only when the mapping
declares an explicit factory object/message. The factory receives a fully typed
`DatabaseRow` and returns the object to append. Identity collisions and mapped
getter availability are checked before collection mutation.

DELETE is enabled only when the mapping explicitly declares `ARRAY_DELETE`.
Targets are removed by descending array index, with the existing BEFORE/AFTER
event semantics. Multi-row INSERT remains unsupported until an atomic
factory-batch contract exists.


## v0.57 — frozen object-table snapshots

Adds an explicit read-only snapshot mode for live object tables.
`ObjectTableStorage~freeze()` captures mapped values once into ordinary
`DatabaseRow` copies. Snapshots can be registered directly with
`ObjectDatabaseEngine~registerSnapshot(...)` or created from an already
registered live table with `snapshotTable(...)`.

Snapshots use the same SQL/JOIN/aggregate machinery as live and file-backed
tables, but later changes to the original ooRexx objects are not visible.
INSERT, UPDATE and DELETE against snapshots are explicitly SQLUNSUPPORTED.
This is deliberately not presented as transaction support; a real object
transaction still requires a unit-of-work implementation.


## v0.58 — recursive CTE predicate/projection correctness repair

Repairs Grok Hell Corpus v2 Q13 rather than treating its prior `PARSE_ERROR` as
a frontier boundary. The original raw ooRexx `NIL object` exception came from an
implicit `.nil` expression-success flag inside a recursive-only predicate
fallback.

The expression contract is now explicit, `NOT LIKE` and `||` are handled by the
shared predicate parser, and the recursive-only NOT LIKE fallback has been
removed. Recursive projection alias parsing now distinguishes top-level
`expr AS alias` from `CAST(expr AS type)`, and recursive outer projection
qualifies CTE rows consistently with the normal alias-relation contract.

Q13 now has an independent hierarchy/path oracle and passes. Grok Hell Corpus
v2 moves from 14/30 to 15/30 with zero wrong results.


## v0.59 — correlated scalar subquery in JOIN ON

Repairs Grok Hell Corpus v2 Q20. The inner join-chain executor previously used
a raw `WHERE` substring search and therefore mistook a subquery-local WHERE for
the outer SELECT WHERE boundary.

JOIN-chain boundary detection is now nesting-aware. When an ON clause contains
a scalar subquery, the hash/equality connector is identified independently from
top-level non-subquery conjuncts, and the complete ON predicate is evaluated
per candidate joined row after correlated scalar binding.

Q20 is independently oracle-backed and passes. Grok Hell Corpus v2 moves from
15/30 to 16/30 with zero wrong results.


## v0.60 — UPDATE ... FROM

Adds a conservative one-source `UPDATE ... FROM` surface. Target and source
aliases are resolved through the ordinary multi-relation definition, WHERE is
evaluated against the joined row, and SET expressions reuse the existing
expression evaluator. Mutation still occurs through the target table's primary
key.

If one target row matches more than one source row the statement is rejected
instead of silently selecting an arbitrary source row.

Grok Hell Corpus v2 Q21 is now independently verified and passes. Because the
hell corpus runs sequentially, its later Q27 oracle also now reflects the salary
mutation performed by Q21. Overall v2 moves from 16/30 to 17/30 with zero wrong
results.


## v0.61 — DELETE ... USING

Adds a conservative one-source `DELETE ... USING` surface. Target and source
aliases are resolved through the ordinary multi-relation definition and the
WHERE predicate is evaluated against combined rows.

A target row is deleted once if any source row satisfies the predicate.
Duplicate source matches therefore do not inflate the affected-row count.
Candidate discovery completes before mutation, and actual deletes are routed
through the target table primary key.

Grok Hell Corpus v2 Q22 is independently oracle-backed and passes. Overall v2
moves from 17/30 to 18/30 with zero wrong results.


## v0.62 — journal UTC timestamps and UNION CORRESPONDING

Authoritative table mutation journal files now include a precise UTC ISO-8601
`timestamp` generated by ooRexx `.DateTime~new~utcIsoDate`. Pending physical
mutations also carry their timestamp so crash recovery can preserve the
original operation time when it has to reconstruct a missing journal record.

Adds top-level two-branch `UNION CORRESPONDING`: columns are matched by output
name, normalized to the common shape, deduplicated with UNION semantics and
then ordered. Grok Hell Corpus v2 Q19 is independently oracle-backed and now
passes, taking the corpus to 19/30 with zero wrong results.


## v0.63 — INTERSECT / EXCEPT CORRESPONDING BY

Extends the set-operation executor with name-based `CORRESPONDING` semantics
and explicit `CORRESPONDING BY (column,...)`.

Normal INTERSECT/EXCEPT continue to align by ordinal. CORRESPONDING aligns by
output column name, while BY selects the exact common columns exposed by the
result. Missing or duplicate BY names are rejected.

Grok Hell Corpus v2 Q28 is independently oracle-backed and now passes:
`EXCEPT CORRESPONDING BY (id)` returns exactly ids 3, 4 and 9, with only the
`id` column in the result. Overall v2 reaches 20/30 PASS with zero wrong results.


## v0.64 — non-recursive multi-CTE dependency resolution

Adds statement-local materialized CTEs for ordinary `WITH` queries. CTE bodies
are executed through the normal SQL facade, materialized into temporary table
objects, and exposed to later CTEs and the outer query through an engine overlay.
This keeps joins, aggregation, filtering, and ordering on the existing executor.

CTE declaration order is authoritative: later CTEs may depend on earlier ones;
forward references are rejected rather than guessed. Temporary CTE tables do
not enter the persistent database catalog.

Grok Hell Corpus v2 Q25 is independently oracle-backed and passes. Overall v2
moves from 20/30 to 21/30 with zero wrong results.


## v0.65 — NATURAL JOIN and DISTINCT aggregate-order semantic lock

Adds a conservative one-link `NATURAL JOIN`. Common columns are discovered by
name, all participate in the equality key, NULL never matches NULL, and
`SELECT *` emits each common column exactly once. With no common columns the
operation is a cross join.

Grok Hell Corpus v2 Q18 is independently oracle-backed and passes.

The Q23 survivor is intentionally not made to pass by inventing grouping
semantics. `SELECT DISTINCT x ORDER BY AVG(y)` without GROUP BY or a projected
aggregate now receives an explicit SQLPARSEERROR explaining that DISTINCT does
not imply GROUP BY.

Overall Hell v2 reaches 22/30 PASS with zero wrong results.


## v0.66 — GROUPING SETS, ROLLUP and CUBE

Adds OLAP grouping by compiling all three surfaces into ordinary grouping-set
passes over the aggregate executor's filtered source rows.

`ROLLUP` expands to successive grouping prefixes and `CUBE` to every subset.
Dimensions omitted from a set project NULL, while the empty grouping set emits
the grand-total aggregate row. Duplicate grouping sets remain duplicate rows.

Grok Hell Corpus v2 Q6, Q7 and Q8 now have independent oracles and pass.
Overall Hell v2 moves from 22/30 to 25/30 with zero wrong results.


## v0.67 — GeoPackage as a native federated table source

NoSQLServer can now open a GeoPackage directly as a read-only database backend.
Tables and columns are discovered from GeoPackage/SQLite metadata and exposed
through the ordinary NoSQLServer table contract.

Geometry BLOBs are not flattened: they become typed `GeoPackageGeometry`
values carrying the GeoPackage geometry type and SRID. Spatial SQL predicates
are intentionally the next layer rather than being faked in this release.

`FederatedDatabaseEngine~addEngine()` generalises federation beyond FILE and
OBJECT providers. The live acceptance run joined the supplied OS Functional
Areas Retail Area Minor related-entity table in one GeoPackage directly to
16,508 Built Address rows in a second GeoPackage. The OS `Within` relationships
produced 54 linked built addresses across 13 Inverness postcodes.

The SQLite transport is isolated behind `tools/gpkg_bridge.c`; source and a
rebuild script are included so the backend contract is not tied to the bundled
Linux x86_64 test binary.


## v0.68 — federated engine facade parity

`FederatedDatabaseEngine` now presents the same ordinary read/query facade as
the file engine: `execute`, `query`, `databaseCore`, `tableMetadata`,
`queryTable`, and `readCatalog`.

The catalog is genuinely federated. It merges persistent FILE tables, live and
frozen OBJECT tables, and tables supplied by arbitrary external engines such as
the v0.67 GeoPackage provider. Consumers such as Database Core and msqlshim no
longer need to know which provider owns a table.

The federated-facade regression supplied by the Virtual RYTA Algorithm Relation
work passes unchanged against v0.68. A new current-surface smoke additionally
proves FILE + SNAPSHOT + GeoPackage metadata/query/catalog operation through one
facade.

Algorithm Relation remains an integration concern: a materialised algorithm
result can be registered as a native frozen object snapshot; NoSQLServer itself
does not acquire algorithm-provider semantics.

## v0.69 — Database Core v0.34 relational-source and geometry compatibility

The namespaced Database Core facade now follows the concrete v0.34 relational
source/table-source contract shape. `databaseCore()~relationalSource` exposes
source identity, endpoint identity, capabilities, discovered relation
descriptors and table bindings; `tableSource(name)` exposes metadata, rows,
query and describe operations over the existing database facade.

The facade remains deliberately namespaced. NoSQLServer and `database_core.cls`
still publish overlapping public class names with different historical
semantics, so v0.69 does not pretend that loading both complete packages into
one ooRexx package namespace is safe. The compatibility target is the v0.34
observable contract, not false class identity.

Geometry now survives the complete metadata/value route. `GEOMETRY` is a common
database type, column metadata retains geometry subtype and SRID, and GeoPackage
values reaching Database Core retain raw GeoPackage geometry bytes plus
`geometryType`, `srid`, and `GPKGBLOBHEX` encoding. Federated metadata lookup
now delegates to the owning provider where that provider supplies metadata, so
POINT/POLYGON and SRID information are not erased by the federation facade.

`SPATIALTYPES` is advertised when the backing engine exposes typed geometry.
`SPATIALFUNCTIONS` is intentionally not advertised: v0.69 does not invent
`ST_WITHIN`, `ST_INTERSECTS`, `ST_DISTANCE`, or an index-backed spatial
predicate implementation.

A latent GeoPackage facade bug was also exposed by the new identity path:
`GeoPackageDatabaseEngine~version` attempted to construct a nonexistent
`.DatabaseVersion`. It now returns the same native `NoSQLServerVersionInfo`
shape as the other NoSQLServer engines.

Acceptance is in `tests/v069_dbcore_v034_compat_smoke.rex`; it exercises a FILE
relation and the bundled GeoPackage fixture through one federated relational
source and proves POINT / SRID 27700 / GPKGBLOBHEX preservation through both
direct and federated Database Core paths.

## v0.70 — provider-neutral federation metadata boundary

v0.69 correctly preserved GeoPackage geometry metadata, but did so by asking an
external engine to construct and return NoSQLServer `DatabaseTableMetadata`.
That was an abstraction leak across ooRexx package boundaries.  The supplied
Virtual RYTA / HardWorld v0.11 external engine demonstrated the failure: its
relation contract remained usable, but its independent package could not
resolve NoSQLServer's `.DatabaseTableMetadata` class when federation invoked
that optional adapter method.

v0.70 restores metadata ownership to federation.  `FederatedDatabaseEngine`
builds neutral metadata from the relation's ordinary `definition`; optional
relation capabilities `geometryColumn`, `geometryType`, and `srid` enrich that
metadata when present.  There are no provider-class tests and no special cases
for GeoPackage, Algorithm Relation, Camera, Librarian, or msqlshim.

This preserves the v0.69 geometry result while restoring v0.68 external-adapter
compatibility.  The release advertises `FEDERATED_PROVIDER_NEUTRAL_METADATA`.

Acceptance includes:

- a self-contained external-package regression whose legacy `tableMetadata()`
  would fail if federation called it;
- Virtual RYTA / HardWorld v0.11 lazy Algorithm Relations through federation;
- Librarian v0.11 lazy evidence relations through the same external-engine
  contract;
- Camera Behaviour v0.26 immutable materialized state registered as ordinary
  NoSQLServer OBJECT/SNAPSHOT relations, including a SQL join between frozen
  Camera regime and regime-class rows;
- the existing Camera Algorithm Relation adapter running unchanged against the
  newer Camera package as a backwards-compatibility probe;
- msqlshim v0.10 rebound to v0.70, including text protocol, compression,
  prepared statements, read-only prepared cursors / `COM_STMT_FETCH`, mixed
  transport concurrency, and FIFO backend fairness.

Camera and Algorithm Relation semantics remain outside NoSQLServer.  In
particular, NoSQLServer does not translate Camera state into policy truth and it
does not execute an algorithm merely because SQL scans a materialized relation.

## v0.71 — provider-neutral external mutation dispatch

v0.70 fixed metadata ownership at the federation boundary, but mutation
routing still contained an older provider assumption.  `INSERT`, `UPDATE` and
`DELETE` were dispatched to OBJECT when the table was an object relation and
to FILE for every other table.  As a result, a mutation against an external
relation was reported as `NOTFOUND` by the file engine even though federation
had already resolved that relation from an external provider.  It also meant a
future writable external provider could never receive the ordinary mutation
messages.

v0.71 resolves the owning provider first, using the same OBJECT -> FILE ->
external precedence as table lookup.  Mutation dispatch is then capability
shaped:

- if no provider owns the relation, the result remains `NOTFOUND`;
- if the owning provider does not implement the requested mutation message,
  the result is `SQLUNSUPPORTED` and names the real relation;
- if the owning provider implements the message, federation delegates to it
  and preserves its normal `DatabaseResult`.

The same provider resolution is now used by `selectWhere` and index-candidate
estimation, removing another implicit "non-object means FILE" assumption.  No
provider class tests were added and no external provider is required to expose
NoSQLServer implementation classes merely to be discovered.

`FEDERATED_PROVIDER_NEUTRAL_MUTATION_DISPATCH` advertises the repaired
boundary.

Acceptance is in `tests/v071_external_mutation_dispatch_smoke.rex`.  Its
read-only external relation intentionally has no mutation API and must return
`SQLUNSUPPORTED`.  A second independently packaged provider implements the
standard `insert`, `insertMany`, `updateWhere`, and `deleteWhere` messages; SQL
must delegate each operation exactly once and return the provider result.

The stock Virtual RYTA / HardWorld v0.11 external engine remains unmodified.
Its Algorithm Relations still materialize only on first row read, execute once,
and now reject attempted SQL mutation as `SQLUNSUPPORTED` instead of the
misleading file-table `NOTFOUND` diagnostic.  Librarian and the existing Camera
Algorithm Relation adapter continue to pass through the same generic external
engine boundary.

## v0.72 — general INNER JOIN ON predicate evaluation

v0.71 still had an older specialised two-table JOIN parser that located the
first `=` in the ON text and treated everything on either side as a column
reference.  A valid predicate such as:

    ON e.order_id = x.order_id
   AND e.product  = x.product

therefore attempted to resolve `x.order_id AND e.product=x.product` as the
right-hand column and failed with `Unknown or ambiguous JOIN right column`.

v0.72 makes the existing SQL predicate parser authoritative for INNER JOIN ON
semantics.  The dedicated two-table engine path is retained only for one plain
column-equality predicate.  Other predicates enter the alias-aware join path.
If an equality term connecting the new relation to an already joined relation
is available, it is used only as a hash candidate generator and the complete
ON predicate is evaluated on the combined row.  If no such equality term is
safe, INNER JOIN falls back to candidate-pair predicate evaluation.

This means equality is now an access-path optimisation rather than an INNER
JOIN grammar restriction.  Supported examples include compound AND/OR
predicates, non-equality column predicates, and expression predicates already
understood by the SQL predicate evaluator.

The release advertises:

    INNER_JOIN_GENERAL_ON_PREDICATE

`INNER_HASH_CHAIN` identifies joins where a safe equality connector was used.
`INNER_PREDICATE_CHAIN` identifies the general predicate fallback.

This release does not broaden LEFT/RIGHT/FULL JOIN semantics and does not add
provider-specific logic for XML, EDIFACT, X12, Algorithm Relations, Camera, or
any other relation provider.  The cross-format experiment that exposed the
bug can therefore use its original compound relational ON predicate without
changing either structured-source adapter.

Acceptance is in `tests/v072_general_join_on_smoke.rex`.  It covers the
original compound-equality failure shape, mixed boolean residual predicates,
a top-level OR, a non-equality column join, and a function-expression join.

## v0.73 — explicit JSON relation projections

v0.73 adds a read-only JSON relation provider without making JSON an implicit
flattening format.  A caller registers one or more explicit projections over a
JSON document.  Each projection declares a row path and the exact columns that
cross into the relational model; nested arrays/objects may be projected as
canonical JSON text, but are never recursively exploded by the provider.

Example:

```rexx
json = .JsonDatabaseEngine~new("orders.json")
cols = .array~new
cols~append(.JsonColumnProjection~new("order_id", "$.order_id", "VARCHAR"))
cols~append(.JsonColumnProjection~new("buyer_id", "$.buyer.id", "VARCHAR"))
cols~append(.JsonColumnProjection~new("product", "$.items[0].product", "VARCHAR"))
json~registerProjection("json_orders", "$.orders[*]", cols)

federated~addEngine(json)
r = federated~execute("SELECT * FROM json_orders WHERE buyer_id='123456';")
```

The provider uses ooRexx 5.3.0's shipped `json.cls` parser directly; no external JSON helper is required.  The path surface is intentionally small and deterministic: `$`, dotted object
members, numeric array indexes and `[*]` in row paths.  v0.73 performs a full
document scan for each read and advertises no JSON indexing or predicate
pushdown.  Mutation is unsupported.  This is an explicit relational projection
boundary, not a replacement for a rich/native JSON document model.

## v0.74 — native ooRexx SQLite binary storage and GeoPackage transport

v0.74 removes the runtime C/SQLite dependency from the GeoPackage provider.
NoSQLServer now reads SQLite 3 database files directly in ooRexx and projects
those decoded rows through the existing relational engine.

The storage layer is deliberately below SQL. `.SQLiteNativeDatabase` decodes
SQLite pages, b-trees, varints, record headers, serial types and overflow
chains; `.SQLiteDatabaseEngine` exposes ordinary rowid tables as read-only
NoSQL relations; `.GeoPackageDatabaseEngine` adds GeoPackage catalog and typed
geometry semantics on top. No second SQL parser or evaluator was introduced.

The native reader is page-oriented. It reads the 100-byte SQLite file header,
then fetches individual database pages with absolute `CHARIN` offsets rather
than loading the complete database into one Rexx string. Supported storage
surfaces include:

- SQLite page sizes from 512 through 65536 bytes, including reserved bytes
- table b-tree interior (`0x05`) and leaf (`0x0d`) pages
- SQLite 1..9 byte varints and signed 64-bit rowids
- record serial types NULL, signed integers, IEEE-754 REAL, TEXT and BLOB
- INTEGER PRIMARY KEY rowid aliases
- table-level primary-key metadata
- payload overflow-page chains
- UTF-8 database text encoding
- ordinary rowid tables discovered directly from `sqlite_schema`

`.SQLiteNativeBlob` preserves BLOB bytes as a binary object and exposes hex
only at a requested string/projection boundary. The GeoPackage provider
promotes only the declared geometry column into `GeoPackageGeometry`, retaining
the original GeoPackageBinary bytes, geometry type and SRID.

The old `GeoPackageDatabaseEngine~new(path, bridge)` second argument remains
accepted so existing v0.67+ callers do not break, but it is now inert. v0.74
never shells to it. `tools/gpkg_bridge`, `tools/gpkg_bridge.c` and
`tools/build_gpkg_bridge.sh` are not present in the release.

New capabilities:

- `SQLITE_NATIVE_BINARY_READ`
- `SQLITE_NATIVE_RELATION_PROVIDER`
- GeoPackage storage identity `SQLITE_GPKG_NATIVE_READONLY`
- generic SQLite storage identity `SQLITE_NATIVE_READONLY`
- access paths `GEOPACKAGE_NATIVE_SQLITE_SCAN` and `SQLITE_NATIVE_SCAN`

The intentionally explicit current boundaries are also part of the contract.
The native reader does not mutate SQLite files, replay WAL/journal state,
execute SQLite bytecode, expose virtual tables, read `WITHOUT ROWID` table
payloads, or decode UTF-16 database text. `WITHOUT ROWID` is detected and
reported as a storage error rather than being misread as an ordinary table.
These are future storage surfaces, not guessed compatibility claims.

`tests/v074_sqlite_native_smoke.rex` exercises a 512-byte-page fixture with an
interior b-tree, 400 rows, 64-bit signed extremes, IEEE-754 REALs, NULL, UTF-8,
BLOBs, TEXT/BLOB overflow payloads, composite primary-key metadata and a
`WITHOUT ROWID` rejection boundary. The same test opens the bundled GeoPackage
with a deliberately nonexistent bridge path and successfully queries it,
proving that the compatibility argument is not executed.


## v0.91: serializable single-table predicate mutations (candidate)

The SQLite writable backend now guards UPDATE/DELETE under BEGIN IMMEDIATE by
comparing its immutable selection snapshot against the **entire live target table**
(including rowids, SQLite type-exact column values, and CREATE TABLE schema).
A concurrent inserted matching row, deleted row, changed value, or changed
schema aborts the whole mutation batch, including previously empty selections.
The comparison is table-scoped, O(table size), and fail-closed: it does not claim
multi-table/global SERIALIZABLE isolation. Other SQL and original readers are
unchanged. Run tools/run_sqlite_rw_v091.sh on an ooRexx 5.3.0 ABI-compatible
host with SQLite3 development headers and Alchemy Objects/Crypto available.
See SQLITE_READ_WRITE_v0.91.md for boundaries and evidence.
