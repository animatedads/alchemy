# Older changes of Ganger (mssqlshim), moved from README.md in v0.1-dev13

What each version brought, in the words written then; limits named here may since have gone.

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

