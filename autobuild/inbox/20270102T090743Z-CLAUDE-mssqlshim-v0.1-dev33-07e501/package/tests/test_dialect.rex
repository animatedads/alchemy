/* test_dialect.rex - T-SQL on NoSQLServer, without a wire.  What Microsoft SQL Server does is the measure; the
 * expected answers here are from Microsoft's documentation of T-SQL, not from a run on a SQL Server.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026.      usage: rexx test_dialect.rex */
root = SysTempFileName("/tmp/mssqlshim-test-??????")
.local~checks = 0; .local~bad = 0
house = .TSqlHouse~new(root)
.local~s = .TSqlSession~new(house, "sa", "master")
say "databases, tables, types"
call is "SELECT DB_NAME()", "master", "a new session is in master"
call ok "CREATE DATABASE Shop"; call fails "CREATE DATABASE Shop", 1801, "a database that is there"
call ok "USE Shop"; call is "SELECT DB_NAME()", "Shop", "USE"; call fails "USE Nowhere", 911, "USE of a database that is not there"
call ok "CREATE TABLE dbo.Orders ([Id] INT IDENTITY(1,1) PRIMARY KEY, [Name] NVARCHAR(50) NOT NULL, Total DECIMAL(10,2) DEFAULT 0, Made DATETIME2 DEFAULT SYSDATETIME(), IsOpen BIT NOT NULL DEFAULT 1, Code CHAR(3) NULL, CONSTRAINT UQ_Orders_Name UNIQUE (Name))"
call fails "CREATE TABLE Orders (X INT)", 2714, "a table that is there"
call fails "CREATE TABLE P (X INT REFERENCES Orders(Id))", 50000, "REFERENCES is refused, not left out"
call fails "CREATE TABLE P (X GEOGRAPHY)", 50000, "a type that is not known"
call is "SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES", "Orders", "INFORMATION_SCHEMA.TABLES, with the name as it was written"
call is "SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE, CHARACTER_MAXIMUM_LENGTH FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME = 'Orders' AND ORDINAL_POSITION = 2", "Name|nvarchar|NO|50", "INFORMATION_SCHEMA.COLUMNS"
call is "SELECT name FROM sys.tables", "Orders", "sys.tables"; call is "SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES", "1", "the views are not tables of the database"
say "INSERT, IDENTITY, DEFAULT"
call done "INSERT INTO Orders (Name, Total) VALUES (N'Ann', 10.5), ('Bob', 20)", "INSERT 2", "two rows"
call is "SELECT SCOPE_IDENTITY(), @@IDENTITY, @@ROWCOUNT", "2|2|2", "SCOPE_IDENTITY, @@IDENTITY and @@ROWCOUNT"
call is "SELECT Id, Name, Total, IsOpen, Code FROM Orders WHERE Id = 1", "1|Ann|10.50|1|NULL", "the defaults are filled; a DECIMAL(10,2) has two places"
call is "SELECT LEN(Made) FROM Orders WHERE Id = 1", "27", "DEFAULT SYSDATETIME() gave a moment"
call fails "INSERT INTO Orders (Name) VALUES (NULL)", 515, "NULL in a NOT NULL column"
r = run("INSERT INTO Orders (Name) VALUES (NULL)"); call check "the message names column and table as SQL Server does", r[1]~fault~message == "Cannot insert the value NULL into column 'Name', table 'Shop.dbo.Orders'; column does not allow nulls. INSERT fails.", r[1]~fault~message
call fails "INSERT INTO Orders (Id, Name) VALUES (9, 'x')", 544, "a value for the IDENTITY column"
call fails "INSERT INTO Orders (Name) VALUES ('Ann')", 2627, "a second Ann (UNIQUE)"
call fails "INSERT INTO Orders (Name) VALUES ('" || copies("n", 51) || "')", 2628, "51 characters in NVARCHAR(50)"
call fails "INSERT INTO Orders (Name, Total) VALUES ('Big', 123456789.12)", 8115, "a number too large for DECIMAL(10,2)"
call fails "INSERT INTO Orders (Name, Total) VALUES ('X', 1, 2)", 110, "more values than columns"
call fails "INSERT INTO Orders (Name, Nope) VALUES ('X', 1)", 207, "a column that is not there"
call done "INSERT INTO Orders (Name) VALUES ('Cy')", "INSERT 1", "after refused rows"; call is "SELECT Id FROM Orders WHERE Name = 'Cy'", "8", "a number of IDENTITY is not given twice, also when its row was refused"
call ok "SET IDENTITY_INSERT Orders ON"; call done "INSERT INTO Orders (Id, Name) VALUES (50, 'Fifty')", "INSERT 1", "with IDENTITY_INSERT ON"; call ok "SET IDENTITY_INSERT Orders OFF"
call done "INSERT INTO Orders (Name) VALUES ('Next')", "INSERT 1", "and the next"; call is "SELECT Id FROM Orders WHERE Name = 'Next'", "51", "goes on after the highest"
call done "INSERT INTO Orders (Name, IsOpen, Code) VALUES ('Di', 'false', 'ab')", "INSERT 1", "a BIT from the text false"; call is "SELECT IsOpen, Code + '|' FROM Orders WHERE Name = 'Di'", "0|ab |", "CHAR(3) is filled with blanks"
call is "INSERT INTO Orders (Name) OUTPUT INSERTED.Id, INSERTED.Name VALUES ('Out')", "53|Out", "OUTPUT INSERTED"
call ok "CREATE TABLE Copy (Id INT IDENTITY(100,10), Name NVARCHAR(50), Total DECIMAL(10,2))"; call done "INSERT INTO Copy (Name, Total) SELECT Name, Total FROM Orders WHERE Total > 0", "INSERT 2", "INSERT from SELECT"
call is "SELECT Id, Name FROM Copy ORDER BY Id", "100|Ann;110|Bob", "IDENTITY(100,10)"
say "SELECT"
call is "SELECT TOP 2 Id, Name AS Who, Total * 2 Doubled FROM dbo.Orders ORDER BY Id", "1|Ann|21.00;2|Bob|40.00", "TOP, AS, a name without AS, dbo."
call names "SELECT TOP 1 Id, Name AS Who, Total * 2 Doubled, Total + 1, o.Code FROM Orders o", "Id Who Doubled  Code", "the names of the columns; an expression has none"
call names "SELECT * FROM Orders WHERE 1 = 0", "Id Name Total Made IsOpen Code", "* gives the columns in their order, also with no row"
call types "SELECT Id, Name, Total, Made, IsOpen, Code FROM Orders WHERE 1 = 0", "INT NVARCHAR DECIMAL DATETIME2 BIT CHAR", "and their types"
call is "SELECT TOP (1) [Name] FROM [Orders] WITH (NOLOCK) ORDER BY [Id] DESC", "Out", "[names], TOP (n), a hint"
call is "SELECT Name + '!' AS N, LEN(Name) L, ISNULL(Code, 'none') C, UPPER(Name) FROM Orders WHERE Id = 1", "Ann!|3|non|ANN", "+ joins texts; LEN; ISNULL has the length of its first value"
call is "SELECT Id + 1, Total + 1 FROM Orders WHERE Id = 1", "2|11.50", "+ adds numbers"
call is "SELECT COUNT(*), SUM(Total), MIN(Id), MAX(Name) FROM Orders", "7|30.50|1|Out", "aggregates"
call is "SELECT IsOpen, COUNT(*) AS N FROM Orders GROUP BY IsOpen ORDER BY IsOpen", "0|1;1|6", "GROUP BY and ORDER BY a column of the list"
call is "SELECT o.Name, c.Id FROM Orders o JOIN Copy c ON c.Name = o.Name WHERE o.Id < 3 ORDER BY c.Id DESC", "Bob|110;Ann|100", "a join with aliases"
call is "SELECT Name FROM Orders WHERE Id IN (SELECT Id - 99 FROM Copy) OR Name LIKE 'F%' ORDER BY 1", "Ann;Fifty", "IN with a subquery, LIKE, ORDER BY 1"
call is "SELECT Name FROM Orders ORDER BY Id OFFSET 1 ROWS FETCH NEXT 2 ROWS ONLY", "Bob;Cy", "OFFSET ... FETCH"
call is "SELECT CASE WHEN Total > 15 THEN 'big' ELSE 'small' END AS Size, IIF(Id = 1, 'one', 'more') FROM Orders WHERE Id <= 2 ORDER BY Id", "small|one;big|more", "CASE and IIF"
call is "SELECT CAST(Total AS INT), CONVERT(VARCHAR(10), Id), CAST('7' AS INT) + 1 FROM Orders WHERE Id = 1", "10|1|8", "CAST and CONVERT"
call is "SELECT CHARINDEX('n', Name), REPLACE(Name, 'n', 'm'), SUBSTRING(Name, 2, 2), LEFT(Name, 1), LTRIM(RTRIM('  x  ')), ABS(-2), ROUND(10.567, 1), 7 % 3 FROM Orders WHERE Id = 1", "2|Amm|nn|A|x|2|10.600|1", "functions of T-SQL; ROUND keeps the places of its value"
call is "SELECT YEAR('2026-12-31'), MONTH('2026-12-31'), DAY('2026-12-31'), DATEDIFF(day, '2026-12-25', '2026-12-31'), DATEADD(month, 2, '2026-12-31')", "2026|12|31|6|2027-02-28 00:00:00.000", "dates"
call is "SELECT Name FROM Orders WHERE Id = 1 UNION ALL SELECT Name FROM Copy WHERE Id = 100 UNION ALL SELECT 'x'", "Ann;Ann;x", "UNION ALL"; call is "SELECT Name FROM Orders WHERE Id = 1 UNION SELECT Name FROM Copy WHERE Id = 100", "Ann", "UNION"
call is "SELECT 1", "1", "SELECT without FROM"; call is "SELECT 'a' + 'b', 2 * 3", "ab|6", "and with expressions"
call is "SELECT DISTINCT IsOpen FROM Orders ORDER BY IsOpen", "0;1", "DISTINCT"
say "a and A are the same (v0.1-dev2)"
call is "SELECT Id FROM Orders WHERE Name = 'ann'", "1", "ann finds Ann, as in SQL Server's usual collation"; call is "SELECT Name FROM Orders WHERE Name LIKE 'b%'", "Bob", "LIKE"; call is "SELECT Name FROM Orders WHERE Id = 1", "Ann", "the text is kept as it was written"
call is "SELECT o.Id FROM Orders o JOIN Copy c ON c.Name = UPPER(o.Name) ORDER BY o.Id", "1;2", "a join of ANN with Ann"; call is "SELECT COUNT(*) FROM Orders WHERE Name IN ('ANN', 'BOB', 'nobody')", "2", "IN"
call is "SELECT COUNT(*) FROM Orders WHERE Code = 'AB '", "1", "a CHAR column, and blanks at the end do not count"
call is "SELECT IsOpen, COUNT(*) FROM Orders GROUP BY IsOpen HAVING COUNT(*) > 1", "1|6", "HAVING"
call is "SELECT o.Name FROM Orders o WHERE EXISTS (SELECT 1 FROM Copy c WHERE c.Name = o.Name) ORDER BY o.Name", "Ann;Bob", "EXISTS with the outer row"
call is "SELECT NULLIF(1, 1), COALESCE(NULL, 'c'), STUFF('abcdef', 2, 3, 'X'), REVERSE('abc'), REPLICATE('ab', 2), DATALENGTH('ab '), LEN('ab '), FLOOR(2.7), CEILING(2.1), POWER(2, 10), SIGN(-3)", "NULL|c|aXef|cba|abab|3|2|2|3|1024|-1", "more functions"
call is "SELECT DATEPART(hour, '2026-12-31 13:14:15'), EOMONTH('2028-02-10'), DATEADD(DAY, 1, '2026-12-31 23:00:00'), DATEDIFF(mm, '2026-01-31', '2027-03-01'), CAST('2026-12-31' AS DATE)", "13|2028-02-29|2027-01-01 23:00:00.000|14|2026-12-31", "more of dates"
call is "SELECT CAST(10.567 AS DECIMAL(10,1)), CAST(-2.9 AS INT), CAST('abc' AS VARCHAR(2)), CAST(1 AS BIT)", "10.6|-2|ab|1", "CAST rounds to a DECIMAL and cuts to an INT"
call ok "CREATE TABLE Z (Id INT, V INT, D DECIMAL(6,2))"; call ok "INSERT INTO Z VALUES (1, 0, 7), (2, 5, 7), (7, 2, 7)"
call is "SELECT 7 / 2, Id / 2, 7.0 / 2, D / 2, 3 * 5 / 2, (Id + 1) / V, 10 / 3.0 FROM Z WHERE Id = 7", "3|3|3.500000|3.500000|7|4|3.333333", "a division of two whole numbers is a whole number; 3 * 5 / 2 is 7"
call fails "SELECT 10 / V FROM Z", 8134, "a zero in a column, below the stroke"; call is "SELECT Id FROM Z WHERE V > 0 AND 10 / V > 3", "7", "a division in WHERE"
call is "SELECT Id FROM Z WHERE V + 1 = 6", "2", "a sum in WHERE (v0.1-dev2)"; call is "SELECT Id FROM Z WHERE V * D > 10 AND Id - 1 > 0 ORDER BY Id", "2;7", "products and differences in WHERE"
call done "UPDATE Z SET D = D + 1 WHERE (V + 1) * 2 = 6", "UPDATE 1", "and in the WHERE of UPDATE"
call ok "DROP TABLE Z"
call fails "SELECT CAST('x' AS INT)", 245, "a text that is no number"; call fails "SELECT 1 / 0", 8134, "division by zero"
call is "SELECT name FROM sys.databases ORDER BY name", "master;Shop", "sys.databases, sorted without case as SQL Server sorts"
call fails "SELECT * FROM Nope", 208, "a table that is not there"; call fails "SELECT Nope FROM Orders", 207, "a column that is not there"; call fails "SELEC 1", 102, "a word that is no statement"
call fails "SELECT 'abc", 105, "a quote that is not closed"; call fails "CREATE TABLE Chk (X INT CHECK (X > 0))", 50000, "what is not supported says so"
say "variables, batches, IF, EXEC"
call is "DECLARE @n INT = 2; SELECT Name FROM Orders WHERE Id = @n", "Bob", "DECLARE with a value"
call is "DECLARE @a INT, @b NVARCHAR(10)" || "0A"x || "SET @a = 40" || "0A"x || "SET @b = N'007'" || "0A"x || "SELECT @a + 2, @b", "42|007", "statements parted by line ends; a text that reads like a number stays a text"
call is "DECLARE @m NVARCHAR(50); SELECT @m = Name FROM Orders WHERE Id = 2; SELECT @m + '?'", "Bob?", "SELECT @variable = column"
call fails "SELECT @nope", 137, "a variable that was not declared"
call is "SELECT @@VERSION", .s~version, "@@VERSION says what this is"
call is "UPDATE Orders" || "0A"x || "SET Total = 1" || "0A"x || "WHERE Id = 8; SELECT @@ROWCOUNT", "1", "UPDATE with SET on its own line is one statement"
call is "IF EXISTS (SELECT 1 FROM Orders WHERE Id = 2) SELECT 'yes'", "yes", "IF EXISTS"; call none "IF NOT EXISTS (SELECT 1 FROM Orders WHERE Id = 2) SELECT 'yes'", "IF NOT EXISTS"
call ok "IF OBJECT_ID('dbo.Copy', 'U') IS NOT NULL DROP TABLE dbo.Copy"; call fails "SELECT 1 FROM Copy", 208, "IF OBJECT_ID ... DROP TABLE"; call ok "DROP TABLE IF EXISTS Copy"; call fails "DROP TABLE Copy", 3701, "DROP of what is not there"
call is "EXEC sp_executesql N'SELECT @a + 1, @b', N'@a int, @b nvarchar(10)', @a = 41, @b = N'007'", "42|007", "sp_executesql with parameters"; call fails "EXEC sp_who2", 2812, "another procedure"
call is "SELECT @p0 + 1, @p1", "6|x", "parameters of the caller", .directory~new~~put(5, "@p0")~~put(.TSqlTyped~new("x", .true), "@p1")
r = run("SET NOCOUNT ON; INSERT INTO Orders (Name) VALUES ('Quiet'); SET NOCOUNT OFF"); call check "SET NOCOUNT ON: no count for the INSERT", r~items = 0, r~items
r = run("PRINT 'hello'"); call check "PRINT is a message, not an error", r[1]~kind == "INFO" & r[1]~fault~message == "hello", r[1]~kind
r = run("INSERT INTO Orders (Name) VALUES ('Ann'); SELECT 'after'"); call check "after a duplicate key the batch goes on, as in SQL Server", r~items = 2 & r[1]~kind == "ERROR" & r[2]~kind == "ROWS", r~items
r = run("SELECT * FROM Nope; SELECT 'after'"); call check "after a table that is not there the batch ends", r~items = 1 & r[1]~kind == "ERROR", r~items
say "UPDATE, DELETE, TRUNCATE"
call done "UPDATE Orders SET Total = Total + 1, IsOpen = 0 WHERE Name = 'Bob'", "UPDATE 1", "UPDATE"; call is "SELECT Total, IsOpen FROM Orders WHERE Name = 'Bob'", "21.00|0", "and what it did"
call fails "UPDATE Orders SET Id = 9 WHERE Id = 1", 8102, "an IDENTITY column cannot be updated"; call fails "UPDATE Orders SET Name = NULL WHERE Id = 1", 515, "NULL by UPDATE"
call done "DELETE FROM Orders WHERE Id > 50", "DELETE 4", "DELETE"; call done "DELETE Orders WHERE Id = 50", "DELETE 1", "DELETE without FROM"
call ok "CREATE TABLE Dv (Id INT IDENTITY, V INT DEFAULT 7, W NVARCHAR(5) DEFAULT 'w')"; call ok "INSERT INTO Dv DEFAULT VALUES"; call is "SELECT Id, V, W FROM Dv", "1|7|w", "DEFAULT VALUES"
call ok "CREATE TABLE Tmp (Id INT IDENTITY, V INT)"; call ok "INSERT INTO Tmp (V) VALUES (1), (2)"; call ok "TRUNCATE TABLE Tmp"; call ok "INSERT INTO Tmp (V) VALUES (3)"; call is "SELECT Id, V FROM Tmp", "1|3", "TRUNCATE empties the table and starts IDENTITY again"
say "transactions: one writer, a copy until COMMIT"
other = .TSqlSession~new(house, "eve", "Shop"); house~lockSeconds = 0.3
call ok "BEGIN TRANSACTION"; call is "SELECT @@TRANCOUNT", "1", "@@TRANCOUNT"; call done "DELETE FROM Orders WHERE Id = 1", "DELETE 1", "a delete in the transaction"; call is "SELECT COUNT(*) FROM Orders WHERE Id = 1", "0", "the session sees its own work"
r = other~run("SELECT COUNT(*) FROM Orders"); call check "another session waits and then gets 1222", r[1]~kind == "ERROR" & r[1]~fault~number = 1222, r[1]~kind
call ok "ROLLBACK"; r = other~run("SELECT COUNT(*) FROM Orders WHERE Id = 1"); call check "after ROLLBACK the row is there for all", r[1]~rows[1][1] = 1, r[1]~kind
call ok "BEGIN TRAN"; call ok "UPDATE Orders SET Total = 99 WHERE Id = 1"; call ok "COMMIT"; r = other~run("SELECT Total FROM Orders WHERE Id = 1"); call check "after COMMIT the change is there for all", r[1]~rows[1][1] == "99.00", r[1]~rows[1][1]
call fails "COMMIT", 3902, "COMMIT without BEGIN"; call fails "ROLLBACK", 3903, "ROLLBACK without BEGIN"
call ok "BEGIN TRAN"; call ok "DELETE FROM Orders"; .s~close; r = other~run("SELECT COUNT(*) FROM Orders"); call check "a line that is cut takes its open work with it", r[1]~kind == "ROWS" & r[1]~rows[1][1] > 0, r[1]~kind
say "a new house on the same folder"
house2 = .TSqlHouse~new(root); .local~s = .TSqlSession~new(house2, "sa", "Shop")
call is "SELECT Name, Total FROM Orders WHERE Id = 1", "Ann|99.00", "the rows are on the disk"; call done "INSERT INTO Orders (Name) VALUES ('Late')", "INSERT 1", "and so is the counter of IDENTITY"; call is "SELECT Id FROM Orders WHERE Name = 'Late'", "56", "a number that a refused row took is not given again"
say "v0.1-dev4: another database by its three-part name, SCOPE_IDENTITY as NUMERIC, a variable lives for one batch"
call ok "USE master"
call is "SELECT Name FROM Shop.dbo.Orders WHERE Id = 1", "Ann", "SELECT from Shop.dbo.Orders while in master"
call is "SELECT p.Name FROM Shop.dbo.Orders o JOIN Shop.dbo.Orders p ON p.Id = o.Id WHERE o.Id = 1", "Ann", "a join of two tables of that database"
call is "SELECT DB_NAME()", "master", "the line is still in master after it"
call fails "SELECT Name FROM Shop.dbo.Nothing", 208, "a table that database has not"
call is "SELECT DB_NAME()", "master", "and still in master after the fault"
call fails "SELECT Name FROM Nowhere.dbo.Orders", 208, "a database that is not there"
call fails "SELECT o.Name FROM Shop.dbo.Orders o JOIN Local l ON l.Id = o.Id", 50000, "tables of two databases in one statement stay refused"
call ok "USE Shop"
call ok "INSERT INTO Orders (Name) VALUES ('Id')"; call types "SELECT SCOPE_IDENTITY(), @@IDENTITY", "DECIMAL DECIMAL", "SCOPE_IDENTITY() and @@IDENTITY are NUMERIC"
call ok "DECLARE @keep INT = 4; SELECT @keep"; call fails "SELECT @keep", 137, "a variable of the batch before is not known"
say "v0.1-dev5: every value has the places of its label; AVG and a quotient have six"
call ok "CREATE TABLE P (Id INT IDENTITY PRIMARY KEY, A DECIMAL(10,2), M MONEY)"; call ok "INSERT INTO P (A, M) VALUES (12.50, 7.5), (0.50, 100)"
call is "SELECT M / 3 FROM P WHERE Id = 1", "2.500000", "a quotient that ends has six places"
call is "SELECT AVG(A), SUM(A) FROM P", "6.500000|13.00", "AVG of a DECIMAL has six places, SUM keeps two"
call types "SELECT AVG(A) FROM P", "DECIMAL", "and it is a DECIMAL"
call ok "DROP TABLE P"
say "v0.1-dev6: the line of an error; SET NOCOUNT ON for a SELECT"
r = run("SELECT 1" || "0A"x || "SELECT 2" || "0A"x || "0A"x || "SELECT * FROM Nope")
call check "the fault has the line of its statement", r[3]~kind == "ERROR" & r[3]~fault~line = 4, r[3]~kind
r = run("SET NOCOUNT ON; SELECT 1"); call check "a SELECT after SET NOCOUNT ON has rows and no count", r[1]~kind == "ROWS" & r[1]~count == .nil & r[1]~rows~items = 1, r[1]~kind
r = run("SET NOCOUNT OFF; SELECT 1"); call check "and with OFF its count again", r[1]~count = 1, r[1]~kind
say "v0.1-dev7: SET LOCK_TIMEOUT"
call is "SELECT @@LOCK_TIMEOUT", "-1", "@@LOCK_TIMEOUT is -1 until it is set"
waiter = .TSqlSession~new(house2, "eve", "Shop"); house2~lockSeconds = 30
call ok "BEGIN TRAN"
r = waiter~run("SET LOCK_TIMEOUT 0"); t0 = time("E"); r = waiter~run("SELECT COUNT(*) FROM Orders"); took = time("E") - t0
call check "SET LOCK_TIMEOUT 0: 1222 at once", r[1]~kind == "ERROR" & r[1]~fault~number = 1222 & took < 1, r[1]~kind took
r = waiter~run("SET LOCK_TIMEOUT 600"); t0 = time("E"); r = waiter~run("SELECT COUNT(*) FROM Orders"); took = time("E") - t0
call check "SET LOCK_TIMEOUT 600: 1222 after 0.6 seconds", r[1]~kind == "ERROR" & r[1]~fault~number = 1222 & took >= 0.55 & took < 2, r[1]~kind took
call ok "ROLLBACK"
r = waiter~run("SELECT @@LOCK_TIMEOUT"); call check "@@LOCK_TIMEOUT says what was set", r[1]~rows[1][1] = 600, r[1]~kind
waiter~close; house2~lockSeconds = 5
say "v0.1-dev8: Ann and ann are one value in PRIMARY KEY and UNIQUE"
call ok "CREATE TABLE People (Name NVARCHAR(20) PRIMARY KEY, Mail VARCHAR(40) UNIQUE, Town NVARCHAR(20), Age INT)"
call done "INSERT INTO People (Name, Mail, Town, Age) VALUES ('Ann', 'ann@x.org', 'Ayr', 30)", "INSERT 1", "the first row"
call fails "INSERT INTO People (Name, Mail) VALUES ('ann', 'other@x.org')", 2627, "ann after Ann in the PRIMARY KEY"
call fails "INSERT INTO People (Name, Mail) VALUES ('ANN  ', 'other@x.org')", 2627, "ANN with blanks at the end"
call fails "INSERT INTO People (Name, Mail) VALUES ('Bob', 'ANN@X.ORG')", 2627, "the same mail in capitals, in UNIQUE"
r = run("INSERT INTO People (Name, Mail) VALUES ('Bob', 'ANN@X.ORG')"); call check "it says UNIQUE KEY, and the PRIMARY one says PK_People", r[1]~fault~message~pos("UNIQUE KEY") > 0, r[1]~fault~message
call fails "INSERT INTO People (Name, Mail) VALUES ('Cy', 'cy@x.org'), ('CY', 'cy2@x.org')", 2627, "two rows of one INSERT that differ in case only"
call is "SELECT COUNT(*) FROM People", "1", "nothing of a refused INSERT was written"
call done "INSERT INTO People (Name, Mail) VALUES ('Bob', 'bob@x.org'), ('Cy', NULL), ('Di', NULL)", "INSERT 3", "other names go in; a NULL in a UNIQUE column is not looked at"
call fails "UPDATE People SET Name = 'ANN' WHERE Name = 'Bob'", 2627, "UPDATE that makes Bob an ANN"
call is "SELECT Name FROM People WHERE Mail = 'bob@x.org'", "Bob", "and Bob is still Bob"
call done "UPDATE People SET Name = 'ANN' WHERE Name = 'ann'", "UPDATE 1", "Ann may become ANN: it is her own row"
call done "UPDATE People SET Age = 31 WHERE Name = 'ann'", "UPDATE 1", "an UPDATE that touches no key is not looked at"
call fails "UPDATE People SET Mail = 'same@x.org' WHERE Name IN ('Bob', 'Cy')", 2627, "UPDATE that gives two rows one mail"
call fails "UPDATE People SET Mail = 'BOB@X.ORG' WHERE Name = 'Di'", 2627, "UPDATE to a mail that another row has in small letters"
call ok "CREATE TABLE Pair (A NVARCHAR(5), B INT, C NVARCHAR(5), PRIMARY KEY (A, B))"
call done "INSERT INTO Pair VALUES ('x', 1, 'p'), ('x', 2, 'q'), ('y', 1, 'r')", "INSERT 3", "a key of two columns"
call fails "INSERT INTO Pair VALUES ('X', 2, 's')", 2627, "X, 2 after x, 2"
call done "INSERT INTO Pair VALUES ('X', 3, 's')", "INSERT 1", "X, 3 is new"
call fails "UPDATE Pair SET B = 1 WHERE A = 'x' AND B = 2", 2627, "UPDATE of the number in a key with a text"
call fails "UPDATE Pair SET A = 'Y' WHERE C = 'p'", 2627, "UPDATE of the text: Y, 1 is there as y, 1"
call done "UPDATE Pair SET A = 'z' WHERE C = 'p'", "UPDATE 1", "to z, 1 it goes"
house3 = .TSqlHouse~new(root); s3 = .TSqlSession~new(house3, "sa", "Shop")
r = s3~run("INSERT INTO People (Name) VALUES ('BOB')"); call check "a new house reads the keys from the catalogue", r[1]~kind == "ERROR" & r[1]~fault~number = 2627, r[1]~kind
s3~close
say "v0.1-dev8: ORDER BY a text column goes without case"
call ok "CREATE TABLE Srt (Id INT IDENTITY PRIMARY KEY, Name NVARCHAR(10), N INT)"; call ok "INSERT INTO Srt (Name, N) VALUES ('cy', 100), ('Bob', 9), ('ann', 10), ('Dee', 5), ('bob', 1)"
call is "SELECT Name FROM Srt ORDER BY Name, Id", "ann;Bob;bob;cy;Dee", "ann, Bob, bob, cy, Dee: not the capitals first"
call is "SELECT Name FROM Srt ORDER BY Name DESC, Id", "Dee;cy;Bob;bob;ann", "DESC"
call is "SELECT Id FROM Srt ORDER BY Name, N", "3;5;2;1;4", "by a column that is not in the list, then by a number"
call is "SELECT TOP 2 Name AS Who FROM Srt ORDER BY Who, Id", "ann;Bob", "by the name the list gave, with TOP"
call is "SELECT Name, N FROM Srt ORDER BY 1, 2", "ann|10;bob|1;Bob|9;cy|100;Dee|5", "by position: the text without case, the number as a number"
call is "SELECT N FROM Srt ORDER BY N", "1;5;9;10;100", "a number column is still sorted as numbers"
call is "SELECT s.Name FROM Srt s ORDER BY s.Name, s.Id", "ann;Bob;bob;cy;Dee", "with a name for the table"
call is "SELECT s.Name FROM Srt s JOIN Srt t ON t.Id = s.Id ORDER BY s.Name, s.Id", "ann;Bob;bob;cy;Dee", "in a join too without case (v0.1-dev12)"
call is "SELECT Name, N * 2 FROM Srt ORDER BY Name, N * 2", "ann|20;bob|2;Bob|18;cy|200;Dee|10", "beside a calculation too"
call ok "DROP TABLE Srt"
call ok "DROP TABLE Pair"; call ok "DROP TABLE People"
say "IF ... ELSE and BEGIN ... END (v0.1-dev9)"
call ok "CREATE TABLE Blocks (A INT)"
call is "IF 1 = 1 SELECT 'then' ELSE SELECT 'else'", "then", "IF true with ELSE"
call is "IF 1 = 2 SELECT 'then' ELSE SELECT 'else'", "else", "IF false with ELSE"
call is "IF NOT EXISTS (SELECT 1 FROM Blocks) BEGIN INSERT INTO Blocks VALUES (1); INSERT INTO Blocks VALUES (2) END SELECT COUNT(*) FROM Blocks", "2", "BEGIN with two statements, and the statement after END"
call is "IF 1 = 2 BEGIN INSERT INTO Blocks VALUES (9) END SELECT COUNT(*) FROM Blocks", "2", "a block that is not run writes nothing"
call is "DECLARE @x INT = 5; IF @x > 3 BEGIN DECLARE @y VARCHAR(10); SET @y = 'big' END; SELECT @y", "big", "a variable set inside BEGIN is there after END"
call is "IF 1 = 1 BEGIN IF 1 = 0 BEGIN SELECT 'a' END ELSE BEGIN SELECT 'b' END END ELSE SELECT 'd'", "b", "blocks and ELSE one inside another"
call is "IF 1 = 2 SELECT 'one' ELSE IF 'Ann' = 'ann' SELECT 'two' ELSE SELECT 'three'", "two", "IF inside ELSE; a text is compared without case"
call is "DECLARE @n INT; IF @n IS NULL SELECT 'null' ELSE SELECT 'set'", "null", "IS NULL"
call is "SELECT 'two words'", "two words", "a text with blanks, alone in a SELECT (dev8 gave a fault of the server)"
call is "DECLARE @n INT; IF NOT @n = 1 SELECT 'not' ELSE SELECT 'unknown is not true'", "unknown is not true", "a comparison with NULL stays not true under NOT"
call is "IF(2 >= 10) SELECT 'as text' ELSE SELECT 'as number'", "as number", "IF with a bracket, numbers compared as numbers"
call is "SELECT CASE WHEN A = 1 THEN 'x' ELSE 'y' END FROM Blocks WHERE A = 1", "x", "the END of a CASE is not the end of a block"
r = run("SELECT 1"||"0a"x||"IF 1 = 1"||"0a"x||"BEGIN"||"0a"x||"  SELECT 2"||"0a"x||"  SELECT * FROM Nope"||"0a"x||"END")
call check "an error inside BEGIN has its line", r[r~items]~kind == "ERROR" & r[r~items]~fault~line = 5, flat(r)
call fails "SELECT 1; BEGIN SELECT 2", 102, "BEGIN without END"
call fails "SELECT 1 ELSE SELECT 2", 156, "ELSE without IF"
r = run("INSERT INTO Blocks VALUES (3); END")
call is "SELECT COUNT(*) FROM Blocks", "2", "a batch whose blocks do not close runs nothing"
call is "IF 1 = 1 AND 2 = 2 SELECT 1", "1", "AND in a condition"
call none "WHILE 1 = 2 BEGIN SELECT 1 END", "WHILE that is not true at once"
call fails "BEGIN TRY SELECT 1 END TRY BEGIN CATCH END CATCH", 50000, "TRY is refused"
call ok "DROP TABLE Blocks"
say "system procedures (v0.1-dev10)"
call ok "CREATE TABLE Sys1 (Id INT IDENTITY PRIMARY KEY, Name NVARCHAR(50) NOT NULL, T DECIMAL(10,2))"; call ok "CREATE TABLE Sys_2 (A CHAR(3))"
r = run("EXEC sp_who")
call check "sp_who: the caller's row", r[1]~kind == "ROWS" & r[1]~rows~items = 1 & r[1]~rows[1][7]~strip == "Shop", flat(r)
call check "sp_who with a login that is not ours: no row", run("sp_who 'nobody'")[1]~rows~items = 0, "rows"
r = run("EXEC sp_tables @table_name = 'Sys[_]%'")
call check "sp_tables: [_] is the underscore itself", r[1]~rows~items = 1 & r[1]~rows[1][3] == "Sys_2", flat(r)
r = run("DECLARE @t NVARCHAR(20) = 'sys1'; EXEC sys.sp_tables @t")
call check "sp_tables: a variable, sys., without case", r[1]~rows~items = 1 & r[1]~rows[1][3] == "Sys1", flat(r)
r = run("exec sp_columns Sys1")
call check "sp_columns: a name without quotes, one row for each column, int identity", r[1]~rows~items = 3 & r[1]~rows[1][6] == "int identity" & r[1]~rows[2][5] = -9 & r[1]~rows[3][9] = 2, flat(r)
r = run("EXEC sp_columns @table_name = N'Sys1', @column_name = 'name'")
call check "sp_columns: one column", r[1]~rows~items = 1 & r[1]~rows[1][17] = 2 & r[1]~rows[1][18] == "NO", flat(r)
r = run("EXEC sp_helpdb 'shop'")
call check "sp_helpdb of one database: two result sets", r~items = 2 & r[1]~rows~items = 1 & r[2]~rows~items = 1, r~items
call fails "EXEC sp_helpdb 'no'", 15010, "sp_helpdb of a database that is not there"
call fails "EXEC sp_columns", 201, "sp_columns without a table"
call fails "EXEC sp_tables @nothing = 1", 8145, "a parameter that is not there"
call fails "EXEC sp_who 'a', 'b'", 8144, "too many arguments"
call fails "EXEC sp_tables @table_qualifier = 'master'", 15250, "another database as qualifier"
call fails "EXEC sp_help", 2812, "sp_help is not one of them"
call ok "DROP TABLE Sys1"; call ok "DROP TABLE Sys_2"
call ok "CREATE TABLE Alt (A INT)"
call ok "DROP TABLE Alt"
say "v0.1-dev11: GROUP BY and DISTINCT go without case"
call ok "CREATE TABLE Grp (Id INT IDENTITY PRIMARY KEY, Name NVARCHAR(10), N INT)"
call ok "INSERT INTO Grp (Name, N) VALUES ('Bob', 1), ('bob', 2), ('ann', 3), ('Ann ', 4), (NULL, 5), (NULL, 6), ('cy', 7)"
call check "GROUP BY: four groups, the blank at the end does not count", run("SELECT Name, COUNT(*), SUM(N) FROM Grp GROUP BY Name")[1]~rows~items = 4, flat(run("SELECT Name, COUNT(*), SUM(N) FROM Grp GROUP BY Name"))
call is "SELECT SUM(N) FROM Grp GROUP BY Name ORDER BY Name", "11;7;3;7", "NULL first, then ann, bob, cy"
call is "SELECT COUNT(*) AS C, SUM(N) AS S FROM Grp WHERE Name IS NOT NULL GROUP BY Name HAVING COUNT(*) > 1 ORDER BY S", "2|3;2|7", "with WHERE and HAVING"
r = run("SELECT Name, COUNT(*) FROM Grp WHERE N < 3 GROUP BY Name")
call check "the spelling answered is one that is stored", r[1]~rows~items = 1 & wordPos(r[1]~rows[1][1], "Bob bob") > 0 & r[1]~columns[1]~name == "Name", flat(r)
call check "DISTINCT: NULL, ann, bob, cy", run("SELECT DISTINCT Name FROM Grp")[1]~rows~items = 4, flat(run("SELECT DISTINCT Name FROM Grp"))
call check "DISTINCT with TOP cuts after the folding", run("SELECT DISTINCT TOP 3 Name FROM Grp WHERE Name IS NOT NULL")[1]~rows~items = 3, flat(run("SELECT DISTINCT TOP 3 Name FROM Grp WHERE Name IS NOT NULL"))
call check "@@ROWCOUNT after DISTINCT", flat(run("SELECT DISTINCT Name FROM Grp; SELECT @@ROWCOUNT"))~pos("4") > 0, flat(run("SELECT DISTINCT Name FROM Grp; SELECT @@ROWCOUNT"))
say "v0.1-dev12: ORDER BY in a join, with DISTINCT and beside a calculation goes without case"
call ok "CREATE TABLE Srt (Id INT IDENTITY PRIMARY KEY, Name NVARCHAR(10), N INT)"; call ok "INSERT INTO Srt (Name, N) VALUES ('cy', 100), ('Bob', 9), ('ann', 10), ('Dee', 5), ('bob', 1)"
j = "FROM Srt s JOIN Srt t ON t.Id = s.Id"
call is "SELECT s.Name" j "ORDER BY s.Name DESC, s.Id", "Dee;cy;Bob;bob;ann", "DESC in a join"
call is "SELECT s.N" j "ORDER BY s.Name, s.N", "10;1;9;100;5", "by a column that is not in the list"
call is "SELECT TOP 2 s.Name" j "ORDER BY s.Name, s.Id", "ann;Bob", "TOP after the sort"
call is "SELECT s.Name" j "ORDER BY s.Name, s.Id OFFSET 1 ROWS FETCH NEXT 2 ROWS ONLY", "Bob;bob", "OFFSET and FETCH after the sort"
call is "SELECT DISTINCT Name FROM Srt ORDER BY Name DESC", "Dee;cy;Bob;ann", "DISTINCT, sorted"
call is "SELECT DISTINCT TOP 2 Name FROM Srt ORDER BY 1", "ann;Bob", "DISTINCT TOP, sorted"
say "v0.1-dev14: RAISERROR, THROW and @@ERROR"
call raised "RAISERROR('one', 16, 1)", "ERROR 50000 16 1 1 one"
call raised "RAISERROR (N'%s has %d of %i', 11, 7, N'Ann', 3, 5)", "ERROR 50000 11 7 1 Ann has 3 of 5"
call raised "DECLARE @m NVARCHAR(50) = 'it''s %s', @n INT = 2, @w VARCHAR(5) = '12'; RAISERROR(@m, 16, @n, @w)", "ERROR 50000 16 2 1 it's 12"
call raised "RAISERROR('[%5d][%-5d][%05d][%+d][%.3d][%x][%#X][%o][%u][%%]', 16, 1, 42, 42, -42, 42, 7, 255, 255, 8, -1)", "ERROR 50000 16 1 1 [   42][42   ][-0042][+42][007][ff][0XFF][10][4294967295][%]"
call raised "RAISERROR('[%6s][%-6s][%.2s][%*s][%-*.*s]', 16, 1, 'abc', 'abc', 'abc', 5, 'abc', 5, 1, 'abc')", "ERROR 50000 16 1 1 [   abc][abc   ][ab][  abc][a    ]"
call raised "RAISERROR('%s and %d', 16, 1, NULL)", "ERROR 50000 16 1 1 (null) and (null)"
call raised "RAISERROR('%I64d', 16, 1, 9223372036854775807)", "ERROR 50000 16 1 1 9223372036854775807"
call raised "RAISERROR('note', 10, 1) WITH NOWAIT", "INFO 50000 0 1 1 note"
call raised "RAISERROR('note', 5, 3)", "INFO 50000 5 3 1 note"
call raised "RAISERROR('%d', 16, 1, 'x')", "ERROR 2786 16 1 1 The data type of substitution parameter 1 does not match the expected type of the format specification."
call raised "RAISERROR('%q', 16, 1)", "ERROR 2787 16 1 1 Invalid format specification: '%q'."
call raised "THROW 2147483647, 'largest', 1", "ERROR 2147483647 16 1 1 largest"
call raised "THROW 50001, 'x is 100%d', 9", "ERROR 50001 16 9 1 x is 100%d"
call raised "DECLARE @n INT = 60000, @m NVARCHAR(9) = N'gone', @s INT = 4; THROW @n, @m, @s;", "ERROR 60000 16 4 1 gone"
do one over .array~of("RAISERROR('a' + 'b', 16, 1)|102", "RAISERROR('a', 16)|102", "RAISERROR 50001 'a'|102", "RAISERROR(50001, 16, 1)|18054", "RAISERROR(50000, 16, 1)|2732", "RAISERROR('a', 19, 1)|2754", "RAISERROR('a', 20, 1) WITH LOG|50000", "RAISERROR('a', 16, 1) WITH LOUD|155", "THROW|10704", "THROW 49999, 'x', 1|35100", "THROW 50001, 'x'|102", "THROW 50001, 'x', 256|220")
  parse var one sql "|" number
  r = run(sql); got = ""
  do a over r; if a~kind == "ERROR" then got = a~fault~number; end
  call check sql "gives" number, got == number, flat(r)
end
r = run("RAISERROR('one', 16, 1)" || "0A"x || "SELECT @@ERROR, 'after'; SELECT @@ERROR"); call check "after RAISERROR the batch goes on; @@ERROR is 50000 once", r~items = 3 & r[2]~rows[1][1] = 50000 & r[3]~rows[1][1] = 0, r~items flat(r)
r = run("SELECT 1; THROW 50001, 'stop', 1; SELECT 'after'"); call check "after THROW the batch ends", r~items = 2 & r[2]~kind == "ERROR", r~items
call is "SELECT @@ERROR", "50001", "@@ERROR lives into the next batch"
r = run("EXEC sp_executesql N'THROW 50001, ''stop'', 1'; SELECT 'after'"); call check "THROW inside sp_executesql ends the outer batch too", r~items = 1, r~items
r = run("DECLARE @t INT = 5" || "0A"x || "IF @t > 3" || "0A"x || "  RAISERROR('too many: %d', 16, 1, @t)" || "0A"x || "ELSE" || "0A"x || "  PRINT 'fine'"); call check "IF, RAISERROR on its line, ELSE", r~items = 1 & r[1]~kind == "ERROR" & r[1]~fault~line = 3 & r[1]~fault~message == "too many: 5", flat(r)
r = run("IF 1 = 1 THROW 50002, 'in an IF', 1; ELSE PRINT 'no'"); call check "IF, THROW, a ; and ELSE", r~items = 1 & r[1]~fault~number = 50002, flat(r)
r = run("IF 1 = 1 BEGIN; THROW 50002, 'in a block', 1; END; SELECT 'after'"); call check "THROW in a block", r~items = 1 & r[1]~fault~number = 50002, flat(r)
r = run("INSERT INTO Orders (Name) VALUES (NULL); IF @@ERROR <> 0 PRINT 'bad'; SELECT @@ERROR"); call check "IF @@ERROR <> 0 sees the refused row", r~items = 3 & r[2]~kind == "INFO", flat(r)
call ok "CREATE TABLE Thr (Throw INT)"; call ok "INSERT INTO Thr (Throw) VALUES (4)"
call is "SELECT Throw FROM Thr WHERE Throw > 3", "4", "a column may be called Throw"
r = run("RAISERROR('%s', 16, 1, '" || copies("x", 3000) || "')"); call check "a long message ends in dots after 2044", r[1]~fault~message~length = 2047 & r[1]~fault~message~right(3) == "...", r[1]~fault~message~length
say "v0.1-dev15: the type of an answer is the declared one"
call types "DECLARE @a NVARCHAR(9) = '12', @b SMALLINT = 12, @c BIT = 1, @d FLOAT = 3, @e DECIMAL(9,2) = 4, @f DATE = '2026-12-31'; SELECT @a, @b, @c, @d, @e, @f", "NVARCHAR SMALLINT BIT FLOAT DECIMAL DATE", "variables"
call is "DECLARE @e DECIMAL(9,2) = 4, @s VARCHAR(2) = 'abc', @r DECIMAL(5,2) = 1.005; SET @s = 'xyz'; SELECT @e, @s, @r", "4.00|xy|1.01", "and the value fits its type"
call is "DECLARE @i INT = 'abc'; SELECT @i", "ERROR 245 Conversion failed when converting the varchar value 'abc' to data type int.", "a text in an INT"
call types "SELECT '12', CAST(12 AS NVARCHAR(5)), CONVERT(VARCHAR(5), 12), CAST('12' AS BIGINT), LEFT('123', 2), LEN('ab'), '1' + '2', CAST('2026-12-31' AS DATE)", "NVARCHAR NVARCHAR VARCHAR BIGINT NVARCHAR INT NVARCHAR DATE", "texts that look like numbers, CAST, functions"
call types "SELECT MAX(Name), MIN(Total) FROM Orders WHERE 1 = 0", "NVARCHAR DECIMAL", "functions of a column, with no rows"
call types "SELECT ISNULL(Code, 'x'), NULLIF(Total, 0) FROM Orders WHERE 1 = 0", "NVARCHAR DECIMAL", "ISNULL and NULLIF, with no rows"
call is "SELECT MAX(Name) FROM Grp WHERE Name = 'nobody'", "NULL", "MAX of nothing"
call types "EXEC sp_executesql N'SELECT @a, @b', N'@a varchar(5), @b tinyint', @a = '7', @b = 7", "VARCHAR TINYINT", "sp_executesql in T-SQL"
call types "SELECT 12, 1.5, 3000000000", "INT DECIMAL BIGINT", "numbers as before"
call ok "CREATE TABLE Cst (B SMALLINT, M MONEY NOT NULL, S SMALLMONEY)"; call ok "INSERT INTO Cst VALUES (7, -12.5, 1.25)"
call types "SELECT CAST(B AS NVARCHAR(7)), CAST(B AS BIGINT), B, M FROM Cst", "NVARCHAR BIGINT SMALLINT MONEY", "CAST of a column, and MONEY"
r = run("CREATE PROCEDURE P @a INT AS BEGIN SELECT @a; END"); call check "CREATE PROCEDURE is refused in words", r~items = 1 & r[1]~fault~number = 50000 & r[1]~fault~message~pos("CREATE PROCEDURE") > 0, flat(r)
r = run("CREATE TRIGGER V ON T AFTER INSERT AS SELECT 1"); call check "CREATE TRIGGER too", r[1]~fault~number = 50000, flat(r)
guard = .Guarded~new(house2, "ben", "Shop"); g = guard~run("IF EXISTS (SELECT * FROM Cst) PRINT 'yes'", .directory~new)
call check "a subclass that refuses a table in perform refuses it in an IF too", g~items = 1 & g[1]~kind == "ERROR" & g[1]~fault~number = 229, g~items
say "v0.1-dev17: + goes by the types of its sides, not by the look of the values"
call ok "CREATE TABLE Pls (Id INT, Nm NVARCHAR(9), C SMALLINT, M DECIMAL(5,2))"; call ok "INSERT INTO Pls VALUES (1, '12', 3, 1.5)"
call is "SELECT Nm + Nm, Nm + '1', Nm + Nm + 'x', p.Nm + p.Nm FROM Pls p", "1212|121|1212x|1212", "two text columns are joined, also when they hold numbers"
call is "SELECT Nm + 1, 1 + Nm, C + Nm, Nm + C + 1, '1' + '2' + 3, 'a' + Nm + 'b', Nm + M, 2 * C + Nm FROM Pls", "13|13|15|16|15|a12b|13.50|18", "a text and a number are added"
call is "DECLARE @p NVARCHAR(9) = '12'; SELECT @p + '1', @p + 1, @p + @p", "121|13|1212", "variables"
call types "DECLARE @p NVARCHAR(9) = '12'; SELECT @p + '1', @p + 1, COALESCE(Nm, 'x') + '6' FROM Pls", "NVARCHAR INT NVARCHAR", "and the types of the answers"
call is "SELECT 'ab' + 1", "ERROR 245 Conversion failed when converting the varchar value 'ab' to data type int.", "a text that is no number"
call is "SELECT Id FROM Pls WHERE Nm + 1 = 13 AND Nm + '1' = '121'", "1", "in WHERE"
call ok "UPDATE Pls SET Nm = Nm + Nm, C = C + 1 WHERE Nm + Nm = '1212'"; call is "SELECT Nm, C FROM Pls", "1212|4", "in UPDATE"
call is "SELECT Name + '-' + CAST(Id AS VARCHAR(5)) FROM Orders WHERE Id = 1", "Ann-1", "a text, a dash and a number that is cast"
say "v0.1-dev17: the order of arithmetic"
call ok "CREATE TABLE Ari (Id INT, C INT, D DECIMAL(5,2))"; call ok "INSERT INTO Ari VALUES (1, 3, 1.5)"
call is "SELECT 2 * C + 1, 10 - C - 1, 10 - C + 1, C + 2 * C, 2 * C * 2 + 1, 1 + 2 + 3 * 4 - 5 FROM Ari", "7|6|8|9|13|10", "* before + and -, and from the left"
call is "SELECT 2 * 3 + 1, 10 - 3 - 1, 2 * (C + 1) - 1, 20 - 2 * C - 1 FROM Ari", "7|6|7|13", "with parentheses"
call is "SELECT C * 2 + D, 7 / 2 * 2 + 1, 10 - 7 % 4 - 1, ABS(C - 5 - 1) FROM Ari", "7.50|7|6|3", "with /, % and in a function"
call is "SELECT 'a' + 'b' + 'c' + 'd' FROM Ari", "abcd", "a chain of texts"; call is "SELECT COUNT(*) + 1 - 1 FROM Ari", "1", "COUNT(*) in a chain"
call is "SELECT SUM(C) * 2 + 1, 10 - SUM(C) - MAX(C), SUM(2 * C + 1), COUNT(*) * 100 / 2 - 1, SUM(C) * 2 FROM Ari", "7|4|7|49|6", "sums with more than one sign"
call is "SELECT Id, 2 * SUM(C) + 1 FROM Ari GROUP BY Id ORDER BY Id", "1|7", "and in groups"
call is "SELECT SUM(C) * 2 + 1, COALESCE(SUM(C), 0) + 1 + 1 FROM Ari WHERE Id = 99", "NULL|2", "a sum of nothing"
call is "DECLARE @s INT; SELECT @s = SUM(C) * 2 + 1 FROM Ari; SELECT @s", "7", "into a variable"
call is "SELECT Id FROM Ari GROUP BY Id HAVING SUM(C) * 2 + 1 = 7", "1", "arithmetic in HAVING (NoSQLServer v0.94-dev20)"
call is "SELECT Id FROM Ari GROUP BY Id HAVING SUM(C) = 3", "1", "a plain sum there is right"
call is "SELECT a.*, 2 * C + 1 FROM Ari a WHERE 2 * C + 1 = 7 AND 10 - C - 1 = 6", "1|3|1.50|7", "beside a.* and in WHERE"
call is "SELECT Id FROM Ari ORDER BY 10 - C - 1", "1", "in ORDER BY"
call ok "UPDATE Ari SET C = 2 * C + 1 - Id, D = 10 - D - 1"; call is "SELECT C, D FROM Ari", "6|7.50", "what UPDATE stores"
call is "DECLARE @n INT = 3; SET @n = 10 - @n - 1; SELECT @n, 10 - @n - 1", "6|3", "in SET"
say "v0.1-dev18: HAVING, and a column beside a sum"
call ok "CREATE TABLE Hav (Id INT, N INT, T VARCHAR(5), D DATE)"; call ok "INSERT INTO Hav VALUES (1, 3, 'a', '2026-01-02'), (1, 4, 'a', '2026-03-02'), (2, 5, 'b', '2027-01-01')"
call is "SELECT Id FROM Hav GROUP BY Id HAVING Id = 1", "1", "a column of GROUP BY alone"; call is "SELECT Id FROM Hav GROUP BY Id HAVING Id > 1", "2", "with >"
call is "SELECT T, COUNT(*) FROM Hav GROUP BY T HAVING T = 'B'", "b|1", "a text there, without case"; call is "SELECT T, COUNT(*) FROM Hav GROUP BY T HAVING T LIKE 'A%'", "a|2", "LIKE"
call is "SELECT Id FROM Hav GROUP BY Id HAVING Id BETWEEN 2 AND 3", "2", "BETWEEN"; call is "SELECT Id FROM Hav GROUP BY Id HAVING Id = 1 OR Id = 2 ORDER BY Id DESC", "2;1", "OR, and ORDER BY"
call is "SELECT Id, SUM(N) FROM Hav WHERE N > 3 OR N = 3 GROUP BY Id HAVING Id = 1 AND SUM(N) = 7", "1|7", "beside a sum, and a WHERE with OR stays whole"
call is "SELECT h.Id FROM Hav h GROUP BY h.Id HAVING h.Id % 2 = 0 AND COUNT(*) = 1", "2", "worked out, with the name of the table"
call is "SELECT YEAR(D), COUNT(*) FROM Hav GROUP BY YEAR(D) HAVING YEAR(D) = 2026", "2026|2", "what is grouped is worked out"
call is "SELECT Id FROM Hav GROUP BY Id HAVING 10 - SUM(N) - 1 = 2", "1", "10 - SUM(N) - 1, from the left"; call is "SELECT Id FROM Hav GROUP BY Id HAVING SUM(N) - COUNT(*) > 4", "1", "two sums"
call is "SELECT Id, COUNT(Id), SUM(Id), MIN(Id), AVG(Id), COUNT(DISTINCT Id) FROM Hav GROUP BY Id ORDER BY Id", "1|2|2|1|1|1;2|1|2|2|2|1", "sums over the column of GROUP BY itself"
call is "SELECT YEAR(D), COUNT(*), SUM(Id * 2) FROM Hav GROUP BY YEAR(D) ORDER BY SUM(Id) DESC, COUNT(Id)", "2027|1|4;2026|2|4", "and over what is grouped, worked out"; call is "SELECT T, COUNT(T), MAX(T) FROM Hav GROUP BY T ORDER BY COUNT(T) DESC", "a|2|a;b|1|b", "a text"
call is "SELECT N + N * CASE WHEN Id = 1 THEN 2 ELSE 0 END, 10 - CASE WHEN Id = 1 THEN N END - 1, CASE WHEN Id = 1 THEN 7 ELSE 0 END / 2 + 1 FROM Hav WHERE N = 3", "9|6|4", "CASE in a chain of signs"
call is "SELECT COUNT(*) FROM Hav HAVING COUNT(*) > 2", "3", "without GROUP BY"; call is "SELECT COUNT(*) FROM Hav HAVING COUNT(*) > 3", "", "and not so many"
call fails "SELECT Id FROM Hav GROUP BY Id HAVING N = 3", 8121, "a column that is not grouped"; call fails "SELECT COUNT(*) FROM Hav HAVING Id = 1", 8121, "or without GROUP BY"
call is "SELECT DISTINCT T FROM Hav WHERE Id IN (SELECT Id FROM Hav GROUP BY Id HAVING Id = 2)", "b", "HAVING in a subquery"; call is "SELECT x.Id FROM (SELECT Id FROM Hav GROUP BY Id HAVING Id = 1) x", "1", "and in a table in parentheses"
call ok "CREATE TABLE Dat (Id INT, D DATE, M DATETIME)"; call ok "INSERT INTO Dat VALUES (1, DATEADD(dd, 1, '2026-01-01'), DATEADD(hour, 2, '2026-01-01'))"; call ok "UPDATE Dat SET D = DATEADD(hour, 30, M)"
call is "SELECT D, M FROM Dat", "2026-01-02|2026-01-01 02:00:00.000", "a DATE column takes a worked out DATETIME"
call is "SELECT Id FROM Hav GROUP BY Id HAVING SUM(N) + Id = 8", "1", "a column beside a sum there"; call is "SELECT Id FROM Hav GROUP BY Id HAVING SUM(N) / 2 = 3", "1", "and a division of integers"
call is "SELECT Id FROM Hav GROUP BY Id HAVING SUM(N) > 6 OR Id = 2", "1;2", "and the two with OR"
call is "SELECT Id, SUM(N) + Id AS Q FROM Hav GROUP BY Id ORDER BY Id", "1|8;2|7", "SUM(N) + Id, which was NULL"; call is "SELECT h.Id * 10 + SUM(h.N) + 1 FROM Hav h GROUP BY h.Id", "18;26", "on both sides"
call is "SELECT T + ':' + CAST(COUNT(*) AS VARCHAR(5)) FROM Hav GROUP BY T", "a:2;b:1", "a text"; call is "SELECT SUM(N) / Id FROM Hav GROUP BY Id", "7;2", "a division of integers"
call is "SELECT DATEADD(day, 1, D), DATEDIFF(year, D, '2030-01-01'), DATEPART(month, D) FROM Hav WHERE Id = 2", "2027-01-02|3|1", "parts of a date as T-SQL writes them; a DATE stays a DATE"
call is "SELECT DATEDIFF(hour, '2026-01-01 10:59:00', '2026-01-01 11:01:00'), DATEDIFF(hour, '2026-01-01 10:00:00', '2026-01-02 11:30:00'), DATEDIFF(hour, '2026-01-01 11:00:00', '2026-01-01 09:59:00')", "1|25|-2", "DATEDIFF counts the hours that begin"
call fails "SELECT DATEADD(hour, 1, D) FROM Hav", 9810, "hours and a DATE"; call is "DECLARE @d DATE = '2026-01-31'; SELECT DATEADD(month, 1, @d)", "2026-02-28", "a variable of type DATE"
call is "SELECT CONCAT(NULL, 'x', 1), CONCAT(NULL, NULL), LEN(CONCAT(T, NULL, 'bc')) FROM Hav WHERE Id = 2", "x1||3", "CONCAT takes NULL as an empty text"
call is "SELECT YEAR(D) AS Y, COUNT(*) FROM Hav GROUP BY YEAR(D) ORDER BY YEAR(D) DESC", "2027|1;2026|2", "ORDER BY what is grouped"; call is "SELECT TOP 1 MONTH(D), SUM(N) FROM Hav GROUP BY MONTH(D) ORDER BY SUM(N) * 2 + 1 DESC", "1|8", "ORDER BY what is worked out, and TOP"
call is "SELECT SUM(N) FROM Hav GROUP BY Id ORDER BY Id DESC", "5;7", "ORDER BY a column that is not in the list"; call fails "SELECT Id FROM Hav GROUP BY Id ORDER BY N", 8127, "and is not grouped"
call is "SELECT CASE Id WHEN 1 THEN 'one' ELSE 'more' END, Id * 2, COUNT(*) FROM Hav GROUP BY Id ORDER BY Id", "one|2|2;more|4|1", "a column of GROUP BY in CASE, which gave its own text back"
call is "SELECT CASE WHEN SUM(N) IS NULL THEN 'none' ELSE 'some' END, CASE WHEN MAX(N) IS NOT NULL THEN 1 ELSE 0 END FROM Hav WHERE Id = 9", "none|0", "IS NULL of a sum"
call ok "INSERT INTO Hav (Id, T) VALUES (3, 'A')"; call is "SELECT UPPER(T), COUNT(*) FROM Hav GROUP BY T ORDER BY T", "A|3;B|1", "groups without case, and worked out"; call ok "DELETE FROM Hav WHERE Id = 3"
call is "SELECT CAST(SUM(N) AS FLOAT), DATEDIFF(day, MIN(D), MAX(D)) FROM Hav WHERE Id = 1", "7|59", "the word day is not a column"
call is "SELECT COALESCE(SUM(N), Id) FROM Hav GROUP BY Id", "7;5", "in COALESCE"; call is "SELECT Id, CASE WHEN SUM(N) > 5 THEN 'many' ELSE 'few' END FROM Hav GROUP BY Id ORDER BY Id", "1|many;2|few", "CASE"
say "v0.1-dev22: WITH, tables in parentheses, CASE in WHERE, UPDATE and DELETE with a join"
call ok "CREATE TABLE Wa (Id INT PRIMARY KEY, N INT, T VARCHAR(5))"; call ok "CREATE TABLE Wb (Id INT, K INT, U VARCHAR(5))"; call ok "INSERT INTO Wa VALUES (1, 3, 'x'), (2, 4, 'y'), (3, 5, NULL)"; call ok "INSERT INTO Wb VALUES (1, 7, 'p'), (3, 9, 'q'), (3, 8, 'r')"
call is "WITH C AS (SELECT Id, SUM(K) AS S FROM Wb GROUP BY Id) SELECT * FROM C ORDER BY S DESC", "3|17;1|7", "WITH"; call is "WITH C AS (SELECT Id FROM Wa), D (X) AS (SELECT Id + 1 FROM C) SELECT C.Id, D.X FROM C JOIN D ON D.X = C.Id ORDER BY C.Id", "2|2;3|3", "two of them, one from the other, and names of columns"
call is "WITH R (N) AS (SELECT 1 UNION ALL SELECT N + 1 FROM R WHERE N < 5) SELECT SUM(N), COUNT(*) FROM R", "15|5", "one that reads itself"; call fails "WITH R (N) AS (SELECT 1 UNION ALL SELECT N + 1 FROM R) SELECT * FROM R", 530, "a hundred rounds at most"
call done "WITH C AS (SELECT Id FROM Wb WHERE K = 7) INSERT INTO Wa (Id, N) SELECT Id + 10, 0 FROM C", "INSERT 1", "before INSERT"; call done "WITH C AS (SELECT Id FROM Wa WHERE N = 0) DELETE FROM Wa WHERE Id IN (SELECT Id FROM C)", "DELETE 1", "before DELETE"
call fails "WITH C AS (SELECT Id + 1 FROM Wa) SELECT * FROM C", 8155, "a column without a name"; call fails "WITH C (A, B) AS (SELECT Id FROM Wa) SELECT * FROM C", 8159, "more names than columns"; call fails "SELECT * FROM (SELECT Id, Id FROM Wa) Q", 8156, "a name twice"
call is "SELECT Q.Id, Wa.T FROM (SELECT Id, MAX(K) AS M FROM Wb GROUP BY Id) Q JOIN Wa ON Wa.Id = Q.Id WHERE Q.M + 1 > 9", "3|NULL", "a join behind a table in parentheses, and arithmetic over it"; call is "SELECT * FROM (SELECT TOP 1 Id, N FROM Wa ORDER BY N DESC) Q", "3|5", "* and TOP"; call is "SELECT Q.A FROM (SELECT Id, N FROM Wa) Q (A, B) WHERE Q.B BETWEEN 3 AND 4", "1;2", "names of its columns"
call is "SELECT Id FROM Wa WHERE CASE WHEN N > 3 THEN 1 ELSE 0 END = 1", "2;3", "CASE in WHERE"; call is "SELECT * FROM Wa a WHERE a.Id = 1 OR CASE a.T WHEN 'y' THEN 'yes' END = 'yes'", "1|3|x;2|4|y", "and * shows the columns of the table only"
call is "SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME LIKE 'ZQ%'", "", "nothing of it stays"
call done "UPDATE a SET a.N = b.K, T = b.U FROM Wa a JOIN Wb b ON b.Id = a.Id WHERE b.K < 9", "UPDATE 2", "UPDATE with a join"; call is "SELECT * FROM Wa", "1|7|p;2|4|y;3|8|r", "  what it stored"; call done "UPDATE Wa SET N = N + 100 FROM Wa, Wb WHERE Wa.Id = Wb.Id AND Wb.K = 9", "UPDATE 1", "with a comma"
call fails "UPDATE a SET a.N = 1 / (b.K - 8) FROM Wa a JOIN Wb b ON b.Id = a.Id", 8134, "a fault"; call is "SELECT N FROM Wa", "7;4;108", "  changes nothing"; call done "DELETE a FROM Wa a JOIN Wb b ON b.Id = a.Id WHERE b.K = 9", "DELETE 1", "DELETE with a join"; call fails "DELETE b FROM Wb b JOIN Wa a ON a.Id = b.Id", 50000, "a table without a key"; call is "SELECT COUNT(*) FROM Wb", "3", "  stays"
say "v0.1-dev21: groups worked out here"
call is "SELECT MAX(N * 2), MIN(N - 1), COUNT(N + 1), AVG(N), MAX(T + 'x') FROM Hav", "10|2|3|4|bx", "sums of what is worked out"; call is "SELECT Id, MAX(N * 2) AS M, COUNT(DISTINCT N % 2) FROM Hav GROUP BY Id ORDER BY M DESC, Id", "2|10|1;1|8|2", "in groups, in order"
call is "SELECT TOP 1 Id FROM Hav GROUP BY Id ORDER BY MAX(N * 2) DESC", "2", "with TOP"; call is "SELECT Id FROM Hav GROUP BY Id ORDER BY MAX(N * 2) OFFSET 1 ROWS", "2", "with OFFSET"; call is "SELECT DISTINCT SUM(N) * 0 + 1 FROM Hav GROUP BY Id", "1", "with DISTINCT"
call is "SELECT MAX(N * 2), COUNT(N * 2) FROM Hav WHERE Id = 99", "NULL|0", "of no row"; call is "SELECT Id, MAX(N * 2) FROM Hav WHERE Id = 99 GROUP BY Id", "", "and no group"; call is "SELECT T, MAX(N * 2) FROM Hav GROUP BY T HAVING MAX(N * 2) > 8", "b|10", "HAVING of one"
call fails "SELECT N, MAX(Id * 2) FROM Hav", 8120, "a column that is not grouped"; call is "SELECT x.S FROM (SELECT Id, SUM(N) + Id AS S FROM Hav GROUP BY Id) x WHERE x.S > 7", "8", "a column beside a sum in a table in parentheses, which was NULL"; call is "SELECT Id FROM Hav WHERE N > (SELECT SUM(N) - Id FROM Hav WHERE Id = 2 GROUP BY Id) ORDER BY Id", "1;2", "and in a subquery"
say "v0.1-dev20: set operations, one table with FROM, functions"
call ok "CREATE TABLE Sa (Id INT, N INT, T VARCHAR(5))"; call ok "CREATE TABLE Sb (Id INT, K INT)"; call ok "INSERT INTO Sa VALUES (1, 3, 'ab'), (2, NULL, NULL), (3, 5, 'c')"; call ok "INSERT INTO Sb VALUES (1, 7), (1, 8), (3, 9)"
call is "SELECT Id FROM Sa UNION ALL SELECT Id FROM Sb UNION SELECT 1", "1;2;3", "from the left: the last UNION takes out every double"; call is "SELECT Id FROM Sb UNION SELECT 2 UNION ALL SELECT 2", "1;3;2;2", "and UNION ALL after it none"
call is "SELECT Id FROM Sa EXCEPT SELECT Id FROM Sb", "2", "EXCEPT"; call is "SELECT Id FROM Sb INTERSECT SELECT Id FROM Sa", "1;3", "INTERSECT"; call is "SELECT Id FROM Sb UNION ALL SELECT Id FROM Sa INTERSECT SELECT 2", "1;1;3;2", "INTERSECT goes first"
call is "SELECT Id AS Z FROM Sa UNION SELECT K FROM Sb ORDER BY Z DESC", "9;8;7;3;2;1", "ORDER BY a name of the first list"; call is "SELECT Id, T FROM Sa UNION ALL SELECT K, 'q' FROM Sb ORDER BY 2, 1 OFFSET 1 ROWS FETCH NEXT 3 ROWS ONLY", "1|ab;3|c;7|q", "by numbers, with OFFSET"
call is "SELECT 'AB' UNION SELECT T FROM Sa WHERE Id = 1", "AB", "texts without case"; call is "SELECT Id FROM Sa WHERE Id = 1 UNION SELECT 1.5", "1.0;1.5", "two kinds of numbers"; call fails "SELECT Id FROM Sa UNION SELECT Id, K FROM Sb", 205, "lists of different length"; call fails "SELECT Id FROM Sa UNION SELECT Id FROM Sb ORDER BY K", 104, "ORDER BY what is not in the list"
call is "SELECT a.Id, Sb.K, c.Id FROM Sa a CROSS JOIN Sb JOIN Sa c ON c.Id = a.Id WHERE Sb.K = 9 ORDER BY a.Id", "1|9|1;2|9|2;3|9|3", "CROSS JOIN, and a table twice"
call is "SELECT Id FROM Sa WHERE ISNULL(N, 0) = 0", "2", "ISNULL in WHERE"; call is "SELECT Id FROM Sa WHERE NULLIF(N, 3) IS NULL", "1;2", "NULLIF, and IS NULL of a function"; call is "SELECT Id FROM Sa WHERE COALESCE(N, NULL) IS NOT NULL AND LEN(T) = 2", "1", "IS NOT NULL"
call done "UPDATE [a] SET [a].[N] = [a].[N] + 1 FROM [dbo].[Sa] AS [a] WHERE [a].[Id] = 1", "UPDATE 1", "UPDATE of an alias, as Entity Framework writes it"; call is "SELECT N FROM Sa", "4;NULL;5", "  that row only"
call done "DELETE FROM [a] FROM [dbo].[Sa] AS [a] WHERE [a].[Id] = 2", "DELETE 1", "and DELETE"; call fails "DELETE FROM a FROM Sa a JOIN Sb b ON a.Id = b.Id", 50000, "with a second table, and no key"; call is "SELECT Id FROM Sa", "1;3", "  and nothing is gone"
call is "SELECT DATENAME(month, '2026-12-31'), DATENAME(weekday, '2026-12-31'), DATENAME(year, '2026-12-31'), DATEFROMPARTS(2024, 2, 29), CONCAT_WS(', ', 'a', NULL, 'b', 3), TRIM('  x ')", "December|Thursday|2026|2024-02-29|a, b, 3|x", "DATENAME, DATEFROMPARTS, CONCAT_WS, TRIM"; call fails "SELECT DATEFROMPARTS(2023, 2, 29)", 289, "a day that is not there"
call is "SELECT DATEADD(second, 5, '2026-12-31 23:59:57'), DATEDIFF(second, '2026-12-31 23:59:57', '2027-01-01 00:00:04'), DATEADD(hour, 30, '2026-02-28 01:02:03')", "2027-01-01 00:00:02.000|7|2026-03-01 07:02:03.000", "seconds are not rounded"
call is "SELECT DATEADD(ms, 5, '2026-12-31 23:59:59.997'), DATEDIFF(ms, '2026-01-01 00:00:00.100', '2026-01-01 00:00:02')", "2027-01-01 00:00:00.003|1900", "milliseconds"; call fails "SELECT DATEDIFF(ms, '2000-01-01', '2026-01-01')", 535, "too many of them"
call is "SELECT CAST('2026-01-01 10:11:12.345' AS DATETIME), CAST('2026-12-31 23:59:59.999' AS DATETIME), CAST('2026-01-01 10:11:29.998' AS SMALLDATETIME), CAST('2026-01-01 23:59:30' AS SMALLDATETIME)", "2026-01-01 10:11:12.347|2027-01-01 00:00:00.000|2026-01-01 10:11:00.000|2026-01-02 00:00:00.000", "DATETIME in parts of 1/300 second, SMALLDATETIME in minutes"
call ok "CREATE TABLE Smd (A SMALLDATETIME)"; call ok "INSERT INTO Smd VALUES ('2026-01-01 10:11:40')"; call is "SELECT A FROM Smd", "2026-01-01 10:12:00.000", "a column of it"
say "v0.1-dev23: temporary tables and table variables"
call ok "CREATE TABLE Ta (Id INT, N INT, T VARCHAR(5))"; call ok "INSERT INTO Ta VALUES (1, 3, 'x'), (1, 4, 'y'), (2, 5, NULL), (3, 1, 'z')"
call ok "CREATE TABLE #t (Id INT IDENTITY PRIMARY KEY, N INT NOT NULL)"; call done "INSERT INTO #t (N) SELECT N FROM Ta", "INSERT 4", "a row goes in"; call is "SELECT t.Id, a.T FROM #t t JOIN Ta a ON a.N = t.N ORDER BY t.Id", "1|x;2|y;3|NULL;4|z", "in a join, in the next batch"
call is "SELECT #t.N FROM tempdb..#t WHERE #t.Id = 2", "4", "its own name before a column, and tempdb.."; call done "UPDATE #t SET N = N + 1 WHERE Id = 2", "UPDATE 1", "UPDATE"; call done "DELETE FROM #t WHERE Id = 1", "DELETE 1", "DELETE"; call is "SELECT Id FROM [#T] WHERE N = 5 ORDER BY Id", "2;3", "the name without case"
call fails "CREATE TABLE #t (X INT)", 2714, "a second one"; r = run("SELECT * FROM #nope"); call check "  a message has the name with its sign", r[1]~fault~message == "Invalid object name '#nope'.", r[1]~fault~message; r = run("INSERT INTO #t (N) VALUES (NULL)"); call check "  also that of a refused row", r[1]~fault~number = 515 & r[1]~fault~message~pos("#t") > 0, r[1]~fault~message
call is "SELECT COUNT(*) FROM sys.tables WHERE name LIKE 'ZQ%'", "0", "no list shows it"; call is "IF OBJECT_ID('tempdb..#t') IS NOT NULL SELECT 'there'", "there", "OBJECT_ID knows it"; call ok "DROP TABLE #t"; call is "IF OBJECT_ID(N'tempdb..#t') IS NULL SELECT 'gone'", "gone", "and knows that it is gone"
call ok "DROP TABLE IF EXISTS #t"; call fails "DROP TABLE #t", 3701, "DROP of one that is not there"; call fails "CREATE TABLE ##g (X INT)", 50000, "a global one"
r = run("EXEC sp_executesql N'CREATE TABLE #i (A INT); INSERT INTO #i VALUES (7); SELECT A FROM #i'"); call check "one that sp_executesql makes", r~lastItem~kind == "ROWS", flat(r); call fails "SELECT * FROM #i", 208, "  goes at its end"
call ok "BEGIN TRAN; CREATE TABLE #r (A INT); ROLLBACK"; call fails "SELECT * FROM #r", 208, "one made in a transaction that is rolled back"; call ok "CREATE TABLE #r (A INT)"; call ok "BEGIN TRAN; INSERT INTO #r VALUES (1); DROP TABLE #r; ROLLBACK"; call is "SELECT COUNT(*) FROM #r", "0", "and one that was dropped there"
two = .TSqlSession~new(.s~house, "two", "Shop"); two~spid = 77; r = two~run("SELECT * FROM #r"); call check "another line does not see it", r[1]~kind == "ERROR" & r[1]~fault~number = 208, r[1]~kind; r = two~run("CREATE TABLE #r (B INT); INSERT INTO #r VALUES (5)"); call is "SELECT COUNT(*) FROM #r", "0", "  and has its own"; two~close
two = .TSqlSession~new(.s~house, "two", "Shop"); two~spid = 77; r = two~run("CREATE TABLE #r (B INT); INSERT INTO #r VALUES (5); SELECT B FROM #r"); call check "closed, its table is gone", r~lastItem~rows[1][1] = 5, r~lastItem~kind; ignore = two~reset("Shop"); r = two~run("SELECT * FROM #r"); call check "reset, too", r[1]~kind == "ERROR", r[1]~kind; two~close
call last "DECLARE @v TABLE (A INT, B VARCHAR(5)); INSERT INTO @v SELECT Id, T FROM Ta; UPDATE @v SET A = 9 WHERE A = 1; SELECT v.A, v.B FROM @v v WHERE v.A > 2 ORDER BY v.B", "9|x;9|y;3|z", "a table variable"
call last "DECLARE @v TABLE (A INT IDENTITY(5,1), B INT); INSERT INTO @v (B) VALUES (7); BEGIN TRAN; INSERT INTO @v (B) VALUES (8); INSERT INTO Ta VALUES (9, 9, 'q'); ROLLBACK; INSERT INTO @v (B) VALUES (9); SELECT A, B FROM @v ORDER BY A", "5|7;6|8;7|9", "a ROLLBACK leaves it alone"; call is "SELECT COUNT(*) FROM Ta", "4", "  and nothing else"
call fails "SELECT * FROM @v", 1087, "it is gone with its batch"; call fails "DECLARE @v TABLE (A INT); DECLARE @v TABLE (B INT)", 134, "twice in one batch"; call is "SELECT COUNT(*) FROM sys.tables WHERE name LIKE 'ZQ%'", "0", "nothing stays"
say "SELECT ... INTO"
call done "SELECT Id, N * 2 AS M, T INTO #c FROM Ta WHERE N > 1", "SELECT 3", "a new table"; call is "SELECT * FROM #c ORDER BY M", "1|6|x;1|8|y;2|10|NULL", "its rows"; call types "SELECT * FROM #c", "INT INT VARCHAR", "its types"; call fails "SELECT 1 AS A INTO #c", 2714, "a name that is taken"
call fails "SELECT Id + 1 INTO Kept FROM Ta", 1038, "a column without a name"; call fails "SELECT Id, N AS Id INTO Kept FROM Ta", 2705, "a name twice"; call ok "WITH C AS (SELECT MAX(N) AS Top1 FROM Ta) SELECT Top1 INTO Kept FROM C"; call is "SELECT Top1 FROM Kept", "5", "behind WITH, as a table that stays"; call ok "DROP TABLE Kept"
call ok "CREATE TABLE #m (N INT)"; do i = 1 to 9; if i = 1 then call ok "INSERT INTO #m VALUES (1)"; else call ok "INSERT INTO #m SELECT N FROM #m"; end; call is "WITH C AS (SELECT N FROM #m) SELECT COUNT(*) FROM C", "256", "more than 200 rows, which failed in v0.1-dev22"; call last "SELECT N INTO #n FROM #m; SELECT SUM(N) FROM #n", "256", "  and INTO"
say "STRING_AGG, and EXISTS beside AND and OR"
call is "SELECT Id, STRING_AGG(T, ', ') WITHIN GROUP (ORDER BY T DESC), COUNT(*) FROM Ta GROUP BY Id ORDER BY Id", "1|y, x|2;2|NULL|1;3|z|1", "in groups, sorted, without NULL"; call is "SELECT STRING_AGG(CAST(N AS VARCHAR(5)), '-') FROM Ta", "3-4-5-1", "of all rows"; call is "SELECT Id FROM Ta GROUP BY Id HAVING STRING_AGG(T, '') = 'xy'", "1", "in HAVING"
call is "SELECT x.L FROM (SELECT STRING_AGG(T, '') WITHIN GROUP (ORDER BY N DESC) AS L FROM Ta) x", "yxz", "in a table in parentheses"; call fails "SELECT STRING_AGG(T) FROM Ta", 174, "without a separator"
call is "SELECT Id FROM Ta WHERE EXISTS (SELECT 1 FROM Ta b WHERE b.Id = Ta.N AND b.Id < 3) OR N = 5 ORDER BY Id", "2;3", "EXISTS beside OR"; call is "SELECT Id FROM Ta WHERE NOT EXISTS (SELECT 1 FROM Ta b WHERE b.N = Ta.Id AND b.T = 'x') AND Id < 4 ORDER BY Id", "1;1;2", "NOT EXISTS beside AND"
call is "SELECT a.Id, CASE WHEN a.N > 4 THEN b.N ELSE a.Id END AS Z, b.* FROM Ta a JOIN Ta b ON b.Id = a.N WHERE CASE WHEN a.T = 'y' THEN 0 ELSE 1 END = 1 ORDER BY Z", "1|1|3|1|z;3|3|1|3|x;3|3|1|4|y", "CASE over a join of tables with the same columns"
call names "SELECT a.Id, [Z] = CASE WHEN a.N > 4 THEN b.N END, b.T FROM Ta a JOIN Ta b ON b.Id = a.N", "Id Z T", "  and its names"; call is "SELECT CASE WHEN a.Id = 1 THEN 'one' ELSE 'a.Id' END, COUNT(*) FROM Ta a, Ta b WHERE a.Id = b.Id GROUP BY CASE WHEN a.Id = 1 THEN 'one' ELSE 'a.Id' END ORDER BY 1", "a.Id|2;one|4", "  with GROUP BY"
call is "SELECT a.Id, b.N FROM Ta a, Ta b WHERE a.Id = b.Id ORDER BY a.Id, b.N", "1|3;1|3;1|4;1|4;2|5;3|1", "one table twice behind a comma, which ignored its WHERE in every version before"; call is "SELECT COUNT(*) FROM Ta a, Ta b WHERE b.N = 5", "4", "  and with a sum"
say "v0.1-dev24: WHILE, conditions, UPDATE and DELETE row by row"
call is "DECLARE @i INT = 0, @s INT = 0; WHILE @i < 9 BEGIN SET @i += 1; IF @i = 2 CONTINUE; IF @i = 4 BREAK; SET @s = @s + @i END SELECT @i, @s", "4|4", "WHILE with BREAK and CONTINUE, and +="
call is "DECLARE @i INT = 3, @n INT = 0; WHILE @i > 0 BEGIN DECLARE @j INT = 2; WHILE @j > 0 BEGIN SET @j -= 1; SET @n += 1; IF @i = 2 BREAK END SET @i = @i - 1 END SELECT @n", "5", "one in the other: BREAK leaves the inner one"
call fails "BREAK", 135, "BREAK alone"; call fails "IF 1 = 1 CONTINUE", 136, "and CONTINUE"; call fails "WHILE 1 = 1", 102, "WHILE without a statement"; r = run("DECLARE @i INT = 1; WHILE 1 = 1 BEGIN SELECT * FROM Nope END SELECT 'after'"); call check "a fault ends it", r~items = 1 & r[1]~kind == "ERROR", flat(r)
call is "IF 1 = 1 AND (2 = 3 OR 'a' LIKE 'A%') AND 2 BETWEEN 1 AND 3 SELECT 'yes'", "yes", "AND, OR, LIKE and BETWEEN"; call is "DECLARE @x INT; IF @x = 1 OR NOT (@x = 1) SELECT 'no' ELSE SELECT 'unknown'", "unknown", "NULL is unknown, and so is its opposite"; call is "DECLARE @x INT; IF @x = 1 OR 2 = 2 SELECT 'yes'", "yes", "  but not beside what is true"
call is "IF 3 IN (1, 2) SELECT 'in' ELSE SELECT 'not'", "not", "IN"; call is "IF 2 IN (SELECT Id FROM Ta) AND 99 NOT IN (SELECT Id FROM Ta) SELECT 'yes'", "yes", "IN with a SELECT"; call is "IF 1 NOT IN (2, NULL) SELECT 'yes' ELSE SELECT 'unknown'", "unknown", "NOT IN with NULL"; call is "IF EXISTS (SELECT 1 FROM Ta WHERE Id = 2) AND NOT EXISTS (SELECT 1 FROM Ta WHERE Id = 77) SELECT 'yes'", "yes", "two EXISTS"
call ok "CREATE TABLE Ua (Id INT, N INT, T VARCHAR(5))"; call ok "INSERT INTO Ua VALUES (1, 3, 'x'), (1, 4, 'y'), (2, 5, NULL), (3, 1, 'z')"; call ok "CREATE TABLE Uk (Id INT IDENTITY PRIMARY KEY, N DECIMAL(5,2), T VARCHAR(5) DEFAULT 'd')"; call ok "INSERT INTO Uk (N, T) SELECT N, T FROM Ua"
call done "UPDATE Ua SET N += 10 WHERE CASE WHEN Id > 1 THEN 1 ELSE 0 END = 1", "UPDATE 2", "CASE in the WHERE of UPDATE, a table without a key"; call is "SELECT N, T FROM Ua ORDER BY N", "3|x;4|y;11|z;15|NULL", "  those rows only"; call done "DELETE FROM Ua WHERE CASE T WHEN 'x' THEN 1 END = 1", "DELETE 1", "and of DELETE"; call is "SELECT N FROM Ua ORDER BY N", "4;11;15", "  one row went"
call is "UPDATE Uk SET N = N / 2, T = DEFAULT OUTPUT INSERTED.Id, DELETED.N, INSERTED.N AS Nu, INSERTED.N - DELETED.N, INSERTED.T, 1 WHERE Id < 3", "1|3.00|1.50|-1.50|d|1;2|4.00|2.00|-2.00|d|1", "OUTPUT of UPDATE"; call names "UPDATE Uk SET N = N OUTPUT INSERTED.*, DELETED.N AS Old, 1 WHERE Id = 1", "Id N T Old ", "  its names"; call is "SELECT @@ROWCOUNT", "1", "  and @@ROWCOUNT"
call is "DELETE TOP (1) FROM Uk OUTPUT DELETED.Id, DELETED.T WHERE N > 2", "3|NULL", "DELETE TOP with OUTPUT, as a queue is read"; call done "UPDATE TOP (2) Uk SET T = 't'", "UPDATE 2", "UPDATE TOP"; call is "SELECT COUNT(*) FROM Uk WHERE T = 't'", "2", "  two rows"; call is "UPDATE Uk SET N = 1 OUTPUT 1 WHERE Id = 99", "", "OUTPUT of no row"
call ok "CREATE TABLE Ul (Id INT, What VARCHAR(9))"; call done "DELETE FROM Uk OUTPUT DELETED.Id, 'gone' INTO Ul WHERE Id = 1", "DELETE 1", "OUTPUT INTO"; call is "SELECT * FROM Ul", "1|gone", "  the row is there"; call is "INSERT INTO Ua (Id, N) OUTPUT INSERTED.Id, INSERTED.T, INSERTED.N * 2 AS D VALUES (7, 8), (8, NULL)", "7|NULL|16;8|NULL|NULL", "INSERT of a table without IDENTITY"
call fails "DELETE FROM Uk OUTPUT INSERTED.Id", 4104, "INSERTED in DELETE"; call is "SELECT COUNT(*) FROM Uk", "2", "  and nothing went"; call is "UPDATE k SET k.N = a.N OUTPUT INSERTED.N, DELETED.N FROM Uk k JOIN Ua a ON a.Id = k.Id", "15.00|2.00", "with a join"; call fails "UPDATE Uk SET Id = 5 OUTPUT INSERTED.Id", 8102, "IDENTITY"; call fails "UPDATE Ua SET T = 'toolong' OUTPUT 1", 2628, "a text that is too long"; call is "SELECT COUNT(*) FROM Ua WHERE T = 'toolong'", "0", "  changes nothing"
call is "SELECT Id, CASE WHEN COALESCE(T, 'none') = 'none' THEN 'no' WHEN NULLIF(N, 11) IS NULL THEN COALESCE(T, '-') ELSE 'yes' END FROM Ua WHERE Id < 4 ORDER BY Id", "1|yes;2|no;3|z", "COALESCE and NULLIF in the condition of CASE"
say "v0.1-dev25: ALTER TABLE, MERGE, views, VALUES as a table"
call ok "CREATE TABLE Al (Id INT IDENTITY PRIMARY KEY, N INT, T VARCHAR(5) DEFAULT 'd')"; call ok "INSERT INTO Al (N, T) VALUES (3, 'x'), (4, 'y'), (5, NULL)"; call ok "DELETE FROM Al WHERE Id = 2"; call ok "ALTER TABLE Al ADD M DECIMAL(5,2), Z INT NOT NULL DEFAULT 7, V INT DEFAULT 4 WITH VALUES"; call is "SELECT * FROM Al", "1|3|x|NULL|7|4;3|5|NULL|NULL|7|4", "ADD: NULL, or the default"
call ok "ALTER TABLE Al DROP COLUMN M, V"; call ok "INSERT INTO Al (N) VALUES (6)"; call is "SELECT * FROM Al WHERE N = 6", "4|6|d|7", "DROP COLUMN; the numbers go on"; call fails "ALTER TABLE Al ADD Q INT NOT NULL", 4901, "NOT NULL without a default"; call fails "ALTER TABLE Al ADD N INT", 2705, "a name twice"; call fails "ALTER TABLE Al DROP COLUMN Id", 4922, "a column of the key"; call fails "ALTER TABLE Al DROP COLUMN Nope", 4924, "one that is not there"
call ok "ALTER TABLE Al ALTER COLUMN N VARCHAR(9) NOT NULL"; call types "SELECT N FROM Al", "VARCHAR", "ALTER COLUMN"; call ok "INSERT INTO Al (N) VALUES ('abc')"; call fails "ALTER TABLE Al ALTER COLUMN N INT", 245, "  a text that is no number"; call is "SELECT COUNT(*), MAX(N) FROM Al", "4|abc", "  and all is as it was"; call ok "DELETE FROM Al WHERE N = 'abc'"; call ok "ALTER TABLE Al ALTER COLUMN N INT"; call fails "ALTER TABLE Al ALTER COLUMN T VARCHAR(5) NOT NULL", 515, "  NULL is there"
call ok "ALTER TABLE Al ADD CONSTRAINT UQ_N UNIQUE (N)"; call fails "INSERT INTO Al (N) VALUES (3)", 2627, "ADD CONSTRAINT UNIQUE"; call ok "ALTER TABLE Al ADD CONSTRAINT DF_Z DEFAULT (8) FOR Z"; call ok "INSERT INTO Al (N) VALUES (9)"; call is "SELECT Z FROM Al WHERE N = 9", "8", "and DEFAULT"; call fails "ALTER TABLE Al ADD PRIMARY KEY (N)", 8111, "a PRIMARY KEY that can be NULL"
call ok "BEGIN TRAN; ALTER TABLE Al ADD Gone INT; ROLLBACK"; call fails "SELECT Gone FROM Al", 207, "ROLLBACK takes it back"
r = run("MERGE [Al] USING (VALUES (20, N'aa', 0), (21, N'bb', 1)) AS i ([N], [T], _Position) ON 1=0 WHEN NOT MATCHED THEN INSERT ([N], [T]) VALUES (i.[N], i.[T]) OUTPUT INSERTED.[Id], i._Position;"); call check "MERGE as Entity Framework Core writes it", flat(r) == flat(run("SELECT Id, N - 20 FROM Al WHERE N >= 20 ORDER BY Id")), flat(r)
call ok "CREATE TABLE Ms (N INT, T VARCHAR(5))"; call ok "INSERT INTO Ms VALUES (3, 'new'), (77, 'ins'), (5, 'del')"; call ok "UPDATE Al SET Z = 7"
call is "MERGE INTO Al WITH (HOLDLOCK) AS t USING Ms AS s ON t.N = s.N WHEN MATCHED AND s.T = 'del' THEN DELETE WHEN MATCHED THEN UPDATE SET t.T = s.T, Z += 1 WHEN NOT MATCHED THEN INSERT (N, T) VALUES (s.N, s.T) WHEN NOT MATCHED BY SOURCE AND t.N = 6 THEN UPDATE SET T = CASE WHEN t.Z = 7 THEN 'gone' END OUTPUT $action, DELETED.T, INSERTED.T, s.N, INSERTED.Z + 100;", "DELETE|NULL|NULL|5|NULL;UPDATE|x|new|3|108;UPDATE|d|gone|NULL|107;INSERT|NULL|ins|77|108", "every clause of it, with OUTPUT"
call is "SELECT N, T, Z FROM Al WHERE N < 10 OR N = 77 ORDER BY N", "3|new|8;6|gone|7;9|d|7;77|ins|8", "  and the rows"; call done "MERGE Ms USING (SELECT N, 'm' AS T FROM Al WHERE N < 10) q ON Ms.N = q.N WHEN MATCHED THEN UPDATE SET T = q.T;", "MERGE 1", "a table without a key"; call is "SELECT T FROM Ms ORDER BY N", "m;del;ins", "  that row only"
call ok "INSERT INTO Ms VALUES (3, 'two')"; call fails "MERGE Al AS t USING Ms AS s ON t.N = s.N WHEN MATCHED THEN UPDATE SET T = s.T;", 8672, "one row twice"; call is "SELECT T FROM Al WHERE N = 77", "ins", "  nothing changed"; call fails "MERGE Al AS t USING Ms AS s ON t.N = s.N WHEN MATCHED THEN INSERT (N) VALUES (1);", 10711, "INSERT of what is there"
call ok "CREATE VIEW Vw AS SELECT N, COUNT(*) AS C FROM Ms GROUP BY N"; call is "SELECT * FROM Vw ORDER BY N", "3|2;5|1;77|1", "a view"; call ok "INSERT INTO Ms VALUES (5, 'x')"; call is "SELECT x.C, a.T FROM dbo.Vw x JOIN Al a ON a.N = x.N + 72", "2|ins", "  it looks each time, and joins"; call ok "CREATE VIEW Vx (A) AS SELECT N + 1 FROM Vw WHERE C > 1"; call is "SELECT Vx.A FROM Vx ORDER BY A", "4;6", "a view of a view, with names"
call is "SELECT COUNT(*) FROM Ms WHERE N IN (SELECT A - 1 FROM Vx)", "4", "  in a subquery"; call done "DELETE FROM Ms WHERE N IN (SELECT N FROM Vw WHERE C = 1)", "DELETE 1", "  and of DELETE"; call ok "CREATE OR ALTER VIEW Vx AS SELECT 5 AS Five"; call is "SELECT * FROM Vx", "5", "CREATE OR ALTER"; call fails "CREATE VIEW Vx AS SELECT 6 AS Six", 2714, "a name that is taken"; call fails "INSERT INTO Vx VALUES (1)", 50000, "a change of a view"
call fails "CREATE VIEW Vy AS SELECT N + 1 FROM Ms", 8155, "a column without a name"; call fails "CREATE VIEW Vy AS SELECT N FROM Ms ORDER BY N", 1033, "ORDER BY in it"; call fails "ALTER VIEW Vx AS SELECT N FROM Nope", 208, "a table that is not there"; call is "SELECT * FROM Vx", "5", "  the old one stays"; call is "SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_TYPE = 'VIEW' ORDER BY 1", "Vw;Vx", "the list of them"; call is "SELECT name FROM sys.views WHERE name = 'Vx'", "Vx", "sys.views"
call ok "BEGIN TRAN; DROP VIEW Vx; ROLLBACK"; call is "SELECT * FROM Vx", "5", "ROLLBACK brings it back"; call ok "DROP VIEW IF EXISTS Vx, Vnone"; call fails "SELECT * FROM Vx", 208, "DROP VIEW"; call fails "DROP VIEW Vx", 3701, "  twice"
call is "SELECT v.a, v.b FROM (VALUES (1, 'x'), (2, NULL), (3, 'z')) AS v (a, b) WHERE v.a <> 2", "1|x;3|z", "VALUES as a table"; call fails "SELECT * FROM (VALUES (1), (2, 3)) v (a)", 10709, "  rows of different length"
call ok "CREATE TABLE Cs (N INT, M INT)"; call ok "INSERT INTO Cs VALUES (1, 2), (5, 6)"; call done "UPDATE Cs SET M = CASE WHEN N IN (5, 7) THEN 0 WHEN N BETWEEN 0 AND 2 THEN N + 10 END", "UPDATE 2", "CASE with IN and BETWEEN in SET"; call is "SELECT M FROM Cs", "11;0", "  its values"
say "v0.1-dev26: subqueries that are worked out first"
call is "SELECT Id FROM Ta WHERE N = (SELECT MAX(N * 2) - 5 FROM Ta)", "2", "a sum of what is worked out"; call is "SELECT Id FROM Ta WHERE N IN (SELECT Id FROM Ta UNION SELECT 4) ORDER BY Id", "1;1;3", "UNION"; call is "SELECT Id FROM Ta WHERE N IN (SELECT N FROM Ta WHERE CASE WHEN T = 'x' THEN 1 END = 1)", "1", "CASE in its WHERE"; call is "SELECT COUNT(*) FROM Ta WHERE EXISTS (SELECT Id FROM Ta WHERE N > 99 UNION SELECT 1 WHERE 1 = 2)", "0", "EXISTS of nothing"
call is "SELECT Id, (SELECT MAX(N + 1) FROM Ta) AS M FROM Ta WHERE N = 5", "2|6", "in the list"; call done "UPDATE Cs SET M = 3 WHERE N = (SELECT MIN(Id * 1) FROM Ta)", "UPDATE 1", "in UPDATE"; call done "DELETE FROM Cs WHERE N IN (SELECT 5 UNION SELECT 6)", "DELETE 1", "and in DELETE"; call is "SELECT name FROM sys.tables WHERE name LIKE 'ZQ%'", "", "nothing stays"; call is "SELECT 1 WHERE EXISTS (SELECT 1 FROM Ta)", "1", "SELECT without FROM, with WHERE"; call is "SELECT 1 WHERE 1 = 2", "", "  that is not true"
say "v0.1-dev27: subqueries that need the row around them"
call ok "CREATE TABLE Ra (Id INT PRIMARY KEY, N INT, T VARCHAR(5))"; call ok "CREATE TABLE Rb (Id INT, K INT)"; call ok "INSERT INTO Ra VALUES (1, 3, 'x'), (2, 5, NULL), (3, NULL, 'y')"; call ok "INSERT INTO Rb VALUES (1, 7), (2, 9), (2, 1)"
call is "SELECT Id FROM Ra WHERE N < (SELECT SUM(K) FROM Rb WHERE Rb.Id = Ra.Id) ORDER BY Id", "1;2", "a value"; call is "SELECT Id FROM Ra WHERE (SELECT COUNT(*) FROM Rb WHERE Rb.Id = Ra.Id) = 2", "2", "on the left"; call is "SELECT Id FROM Ra p WHERE N = (SELECT MAX(N) FROM Ra q WHERE q.Id <= p.Id) ORDER BY Id", "1;2", "one table within and without"
call is "SELECT Id FROM Ra WHERE N IN (SELECT K - 4 FROM Rb WHERE Rb.Id = Ra.Id) ORDER BY Id", "1;2", "IN"; call is "SELECT Id FROM Ra WHERE EXISTS (SELECT 1 FROM Rb WHERE K > N + 4)", "1", "an outer column without its table"; call is "SELECT Id FROM Ra WHERE EXISTS (SELECT 1 FROM Rb WHERE Rb.Id = Ra.Id AND K > N) OR T = 'Y' ORDER BY Id", "1;2;3", "EXISTS beside OR"
call is "SELECT Id FROM Ra WHERE N > ALL (SELECT K FROM Rb WHERE Rb.Id = Ra.Id AND K < 4) ORDER BY Id", "1;2;3", "ALL of nothing"; call is "SELECT Id FROM Ra WHERE N >= ALL (SELECT N FROM Ra)", "", "ALL with a NULL"; call is "SELECT Id FROM Ra WHERE N < ANY (SELECT K FROM Rb) ORDER BY Id", "1;2", "ANY"; call is "SELECT Id FROM Ra WHERE T = SOME (SELECT 'X')", "1", "SOME, without case"
call fails "SELECT Id FROM Ra WHERE N = (SELECT K FROM Rb WHERE Rb.Id = Ra.Id)", 512, "two values"; call fails "SELECT Id FROM Ra WHERE N = (SELECT Id, K FROM Rb WHERE Rb.Id = Ra.Id)", 116, "two columns"; call fails "SELECT Id FROM Ra WHERE N > (SELECT MAX(K) FROM Nosuch WHERE Nosuch.Id = Ra.Id)", 208, "no such table"
call is "SELECT TOP 1 Id, M = N FROM Ra WHERE N < (SELECT MAX(K) FROM Rb WHERE Rb.Id = Ra.Id) ORDER BY M DESC", "2|5", "TOP and a name before ="; call is "SELECT p.*, r.K FROM Ra p JOIN Rb r ON r.Id = p.Id WHERE N < (SELECT MAX(K) FROM Rb c WHERE c.Id = p.Id) ORDER BY p.Id, K", "1|3|x|7;2|5|NULL|1;2|5|NULL|9", "a join"; call is "SELECT Id, CASE WHEN CASE WHEN N > 3 THEN 1 ELSE 0 END = 1 THEN 'a' ELSE 'b' END FROM Ra ORDER BY Id", "1|b;2|a;3|b", "CASE in the condition of a CASE"
call done "UPDATE Ra SET N = (SELECT MIN(K) FROM Rb WHERE Rb.Id = Ra.Id) WHERE N < (SELECT MAX(K) FROM Rb WHERE Rb.Id = Ra.Id)", "UPDATE 2", "UPDATE"; call done "UPDATE p SET N = N + 1 FROM Ra p WHERE N < (SELECT MAX(K) FROM Rb WHERE Rb.Id = p.Id)", "UPDATE 1", "UPDATE ... FROM"; call is "SELECT Id, N FROM Ra ORDER BY Id", "1|7;2|2;3|NULL", "the right rows"
call done "DELETE FROM Ra WHERE NOT EXISTS (SELECT 1 FROM Rb WHERE Rb.Id = Ra.Id)", "DELETE 1", "DELETE"; call done "DELETE p FROM Ra p WHERE N = (SELECT MAX(K) FROM Rb WHERE Rb.Id = p.Id)", "DELETE 1", "DELETE ... FROM"; call is "SELECT Id FROM Ra", "2", "the right ones"; call fails "UPDATE Rb SET Id = (SELECT MAX(Nosuch) FROM Ra WHERE Ra.Id = Rb.Id)", 207, "no such column"
call fails "SELECT SUM(Nosuch) FROM Rb GROUP BY Id", 207, "misspelt in a sum: NULL before"; call fails "SELECT Id, Nosuch FROM Rb GROUP BY Id", 207, "in the list: a text before"; call fails "SELECT Nosuch, COUNT(*) FROM Rb GROUP BY Nosuch", 207, "in GROUP BY"; call fails "SELECT Id FROM Rb GROUP BY Id HAVING SUM(Nosuch) > 1", 207, "in HAVING"; call is "SELECT COUNT(*), MAX(DATEDIFF(day, '2026-01-01', '2026-01-03')), MAX(CASE WHEN K = 9 THEN 'Nosuch' ELSE 'a' END) FROM Rb", "3|2|Nosuch", "parts of a date and texts are no columns"
call is "SELECT c.name, c.column_id, t.name, c.max_length, c.is_nullable FROM sys.columns c JOIN sys.types t ON t.user_type_id = c.user_type_id WHERE c.object_id = OBJECT_ID('dbo.Ra') ORDER BY c.column_id", "Id|1|int|4|0;N|2|int|4|1;T|3|varchar|5|1", "sys.columns, sys.types, OBJECT_ID"
call is "SELECT o.name, s.name FROM sys.objects o JOIN sys.schemas s ON s.schema_id = o.schema_id WHERE o.name LIKE 'R_'  ORDER BY o.name", "Ra|dbo;Rb|dbo", "sys.objects, sys.schemas"; call is "SELECT name FROM sys.tables t WHERE name LIKE 'R_' AND (SELECT COUNT(*) FROM sys.columns c WHERE c.object_id = t.object_id) = 3", "Ra", "object_id stays"; call is "SELECT OBJECT_ID('Nosuch')", "NULL", "NULL"
call is "SELECT COUNT(*) FROM sys.tables WHERE name LIKE 'ZQ%'", "0", "nothing stays"
say "v0.1-dev28: window functions, APPLY, ORDER BY of what is not in the list"
call ok "CREATE TABLE Xwa (Id INT, N INT, T VARCHAR(10), D DECIMAL(7,2))"; call ok "CREATE TABLE Xwb (Id INT, K INT)"; call ok "INSERT INTO Xwa VALUES (1, 3, 'x y', 1.50), (2, 5, NULL, -2.25), (3, NULL, 'Yz', 10.00), (4, 5, '', 0)"; call ok "INSERT INTO Xwb VALUES (1, 7), (2, 9), (2, 1)"
call is "SELECT Id, ROW_NUMBER() OVER (ORDER BY N DESC, Id) FROM Xwa ORDER BY Id", "1|3;2|1;3|4;4|2", "ROW_NUMBER: NULL is the lowest"; call is "SELECT Id, RANK() OVER (ORDER BY N), DENSE_RANK() OVER (ORDER BY N) FROM Xwa ORDER BY Id", "1|2|2;2|3|3;3|1|1;4|3|3", "RANK, DENSE_RANK"; call is "SELECT Id, SUM(N) OVER (PARTITION BY N) FROM Xwa ORDER BY Id", "1|3;2|10;3|NULL;4|10", "PARTITION BY"
call is "SELECT Id, SUM(Id) OVER (ORDER BY Id) AS S, COUNT(*) OVER () AS C FROM Xwa WHERE Id > 1 ORDER BY Id DESC", "4|9|3;3|5|3;2|2|3", "a running sum"; call is "SELECT Id, LAG(Id) OVER (ORDER BY Id), LEAD(Id, 2, 0) OVER (ORDER BY Id DESC) FROM Xwa ORDER BY Id", "1|NULL|0;2|1|0;3|2|1;4|3|2", "LAG, LEAD"; call is "SELECT Id, SUM(Id) OVER (ORDER BY Id ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING) FROM Xwa ORDER BY Id", "1|3;2|6;3|9;4|7", "a frame"; call is "SELECT Id, AVG(N) OVER (ORDER BY Id) FROM Xwa ORDER BY Id", "1|3;2|4;3|4;4|4", "AVG of INT"
call is "SELECT Q.Id FROM (SELECT Id, ROW_NUMBER() OVER (ORDER BY Id) AS R FROM Xwa) Q WHERE Q.R BETWEEN 2 AND 3 ORDER BY Q.Id", "2;3", "a page of rows"; call is "SELECT COUNT(*) FROM (SELECT ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS R FROM Xwa) Q WHERE Q.R <= 3", "3", "ORDER BY (SELECT NULL)"; call is "SELECT TOP 2 a.Id, ROW_NUMBER() OVER (PARTITION BY a.Id ORDER BY K DESC) AS R FROM Xwa a JOIN Xwb b ON a.Id = b.Id ORDER BY a.Id DESC, R", "2|1;2|2", "over a join, with TOP"
call fails "SELECT RANK() OVER () FROM Xwa", 4112, "needs ORDER BY"; call fails "SELECT SUM(T) OVER () FROM Xwa", 8117, "no number"; call fails "SELECT N, RANK() OVER (ORDER BY N) FROM Xwa GROUP BY N", 50000, "beside GROUP BY"
call is "SELECT a.Id, q.K FROM Xwa a CROSS APPLY (SELECT K FROM Xwb WHERE Xwb.Id = a.Id) q ORDER BY a.Id, q.K", "1|7;2|1;2|9", "CROSS APPLY"; call is "SELECT a.Id, q.K FROM Xwa a OUTER APPLY (SELECT TOP 1 K FROM Xwb WHERE Xwb.Id = a.Id ORDER BY K DESC) AS q ORDER BY a.Id", "1|7;2|9;3|NULL;4|NULL", "OUTER APPLY with TOP"; call is "SELECT a.Id, V.X FROM Xwa a CROSS APPLY (VALUES (a.Id), (a.N)) V (X) WHERE a.Id < 3 ORDER BY a.Id, V.X", "1|1;1|3;2|2;2|5", "APPLY with VALUES"
call is "SELECT a.Id, r.P FROM Xwa a CROSS APPLY (SELECT SUM(K) AS S FROM Xwb WHERE Xwb.Id = a.Id) q CROSS APPLY (SELECT q.S + a.Id AS P) r WHERE r.P > 0 ORDER BY a.Id", "1|8;2|12", "one that reads the other"; call fails "SELECT a.Id FROM Xwa a CROSS APPLY dbo.F(a.Id) x", 50000, "a function"
call is "SELECT Id FROM Xwa ORDER BY N, Id", "3;1;2;4", "ORDER BY of two, one not in the list"; call is "SELECT T FROM Xwa ORDER BY N + Id, Id", "Yz;x y;NULL;", "of what is worked out"; call is "SELECT Id FROM Xwa WHERE Id = 1.0 OR Id IN (2.0, 7)", "1;2", "a number with a point beside INT"; call is "SELECT Id FROM Xwa WHERE Id > 2.5", "3;4", "and with a part"
call is "SELECT (SELECT MAX(K) FROM Xwb), COUNT(*) FROM Xwa", "9|4", "a subquery beside a sum"; call is "SELECT COUNT(*) + (SELECT MAX(K) FROM Xwb) FROM Xwa", "13", "and added to it"; call fails "SELECT Id FROM Xwa WHERE Id = 1 AND Nosuch > 1", 207, "misspelt in WHERE"; call is "SELECT COUNT(*) FROM sys.tables WHERE name LIKE 'ZQ%'", "0", "nothing stays"
call ok "USE master"; call ok "DROP DATABASE Shop"; call fails "USE Shop", 911, "DROP DATABASE"
call tsqlRemoveTree root
say; say .checks "checks," .bad "failed"
exit .bad > 0

/* the last answer as: kind number severity state line message */
raised: procedure expose bad good checks failed s
  use arg sql, want
  r = run(sql); a = r[r~items]; got = a~kind
  if a~fault \== .nil then got = a~kind a~fault~number a~fault~class a~fault~state a~fault~line a~fault~message
  call check sql~left(70), got == want, got
  return

run: procedure
  use arg sql, parameters = (.directory~new)
  return .s~run(sql, parameters)
flat: procedure
  use arg answers
  out = .array~new
  do a over answers
    if a~kind == "ERROR" then return "ERROR" a~fault~number a~fault~message
    if a~kind \== "ROWS" then iterate
    rows = .array~new
    do r over a~rows
      line = .array~new
      do v over r; if v == .nil then line~append("NULL"); else line~append(v); end
      rows~append(line~makeString("L", "|"))
    end
    out~append(rows~makeString("L", ";"))
  end
  return out~makeString("L", " // ")
is: procedure
  use arg sql, want, what, parameters = (.directory~new)
  got = flat(run(sql, parameters))
  call check what, got == want, got "(wanted" want || ")"
  return
last: procedure                             /* of several answers the last one */
  use arg sql, want, what
  r = run(sql); got = flat(.array~of(r~lastItem)); call check what, got == want, got "(wanted" want || ")"
  return
none: procedure
  use arg sql, what
  r = run(sql)
  call check what, r~items = 0, flat(r)
  return
ok: procedure
  use arg sql
  r = run(sql)
  bad = ""
  do a over r; if a~kind == "ERROR" then bad = a~fault~number a~fault~message; end
  call check sql~left(60), bad == "", bad
  return
done: procedure
  use arg sql, want, what
  r = run(sql)
  got = ""
  do a over r; if a~kind == "DONE" then got = a~word a~count; if a~kind == "ERROR" then got = "ERROR" a~fault~number a~fault~message; end
  call check what, got == want, got
  return
fails: procedure
  use arg sql, number, what
  r = run(sql)
  got = "no error"
  do a over r; if a~kind == "ERROR" then got = a~fault~number; end
  call check what "(" || number || ")", got == number, got flat(r)
  return
names: procedure
  use arg sql, want, what
  r = run(sql); got = ""
  if r[1]~kind == "ROWS" then do; l = .array~new; do c over r[1]~columns; l~append(c~name); end; got = l~makeString("L", " "); end
  else got = flat(r)
  call check what, got == want, got
  return
types: procedure
  use arg sql, want, what
  r = run(sql); got = ""
  if r[1]~kind == "ROWS" then do; l = .array~new; do c over r[1]~columns; l~append(c~type); end; got = l~makeString("L", " "); end
  else got = flat(r)
  call check what, got == want, got
  return
check: procedure
  use arg what, good, got
  .local~checks = .checks + 1
  if good then return
  .local~bad = .bad + 1
  say "FAILED" what; say "       got:" got
  return
::requires "TSqlDialect.cls"
::class Guarded subclass TSqlSession
::method perform
  use arg statement, answers
  if statement~upper~pos("FROM CST") > 0 then self~fail(229, 14, "The SELECT permission was denied on the object 'Cst'.")
  self~perform:super(statement, answers)
