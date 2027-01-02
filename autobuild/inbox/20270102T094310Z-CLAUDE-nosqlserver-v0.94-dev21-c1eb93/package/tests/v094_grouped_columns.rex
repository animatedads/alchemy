/* v094_grouped_columns.rex - dev21: a column of GROUP BY in HAVING, and beside an aggregate in one expression.  Until dev20 the first gave
   no row and the second NULL, both without an error.
   Architecture: Tom Dyer ("Continue", 1 January 2027, 19:45, to the question whether these two may be mended).  Code: Claude (Opus 5.6).
   usage: rexx v094_grouped_columns.rex <folder>                                                                                       */
parse arg work
.local~fails = 0; .local~checks = 0
call SysMkDir work"/a"; call SysMkDir work"/b"
.local~kind = "db2"; .local~db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work"/a"), "ANN", "S", "S"); call all
.local~kind = "plain"; .local~db = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work"/b")); call all
say .checks "checks," .fails "failed"; exit .fails > 0
all:
call ok "CREATE TABLE P (ID INTEGER, C INTEGER, T VARCHAR(5))"; call ok "INSERT INTO P VALUES (1, 3, 'a'), (1, 4, 'b'), (2, NULL, 'a'), (3, 5, 'SUM(')"
say "== a column beside an aggregate:" .kind
call is "SELECT ID AS A, SUM(C) + ID AS B FROM P GROUP BY ID", "1|8;2|-;3|8"; call is "SELECT ID AS A, COUNT(*) * ID AS B FROM P GROUP BY ID", "1|2;2|2;3|3"; call is "SELECT ID AS A, SUM(C) * 2 + ID - 1 AS B FROM P GROUP BY ID", "1|14;2|-;3|12"; call is "SELECT ID AS A, MAX(C) - MIN(C) + ID AS B FROM P GROUP BY ID", "1|2;2|-;3|3"
call is "SELECT ID AS A, COALESCE(SUM(C), ID) AS B FROM P GROUP BY ID", "1|7;2|2;3|5"; call is "SELECT ID AS A, COALESCE(SUM(C), 9) AS B FROM P GROUP BY ID", "1|7;2|9;3|5"; call is "SELECT X.ID AS A, SUM(Y.C) * X.ID AS B FROM P X JOIN P Y ON Y.ID = X.ID GROUP BY X.ID", "1|14;2|-;3|15"
call is "SELECT Q.S AS A FROM (SELECT ID, COUNT(*) + ID AS S FROM P GROUP BY ID) Q", "3;3;4"; call is "SELECT COUNT(*) + 1 AS A FROM P WHERE ID = 9", "1"
call no "SELECT ID AS A, SUM(C) + C AS B FROM P GROUP BY ID"; call no "SELECT SUM(C) + ID AS B FROM P"; call no "SELECT ID AS A, SUM(C) + NOPE AS B FROM P GROUP BY ID"; call no "SELECT ID AS A, COALESCE(SUM(C), C) AS B FROM P GROUP BY ID"
say "== HAVING:" .kind
do x over .array~of("ID = 1|1", "1 = ID|1", "ID <> 1|2;3", "ID > 1|2;3", "ID = 1 OR ID = 3|1;3", "ID = 1 OR ID = 2 AND COUNT(*) = 2|1", "(ID = 1 OR ID = 2) AND COUNT(*) = 1|2", "NOT ID = 1|2;3", "NOT (ID = 1 OR ID = 2)|3", "ID BETWEEN 2 AND 3|2;3", "ID > 1 AND COUNT(*) = 1|2;3", ,
  "SUM(C) IS NULL|2", "SUM(C) IS NOT NULL|1;3", "SUM(C) IS NULL OR ID = 3|2;3", "ID IS NOT NULL|1;2;3", "ID + 1 = 2|1", "SUM(C) + ID = 8|1;3", "SUM(C) > ID + 3|1", "MAX(C) > ID + 1|1;3", "NOT (SUM(C) = 7)|3", "SUM(C) = 7|1", "COUNT(*) > 1|1", "SUM(C) * 2 + 1 = 15|1", "COUNT(*) > (SELECT MIN(ID) FROM P)|1")
  parse var x c "|" want; call is "SELECT ID AS A FROM P GROUP BY ID HAVING" c, want
end
do x over .array~of("T = 'a'|a", "T = 'SUM('|SUM(", "T LIKE 'S%'|SUM(", "T <> 'a' OR COUNT(*) = 2|a;b;SUM("); parse var x c "|" want; call is "SELECT T AS A FROM P GROUP BY T HAVING" c, want; end
call is "SELECT X.ID AS A FROM P X JOIN P Y ON Y.ID = X.ID GROUP BY X.ID HAVING X.ID < 3", "1;2"; call is "SELECT COUNT(*) AS A FROM P HAVING COUNT(*) > 3", "4"; call is "SELECT COUNT(*) AS A FROM P HAVING COUNT(*) > 4", ""
call is "SELECT ID AS A FROM P WHERE ID IN (SELECT ID FROM P GROUP BY ID HAVING ID = 2)", "2"; call is "SELECT ID AS A FROM P WHERE ID NOT IN (SELECT ID FROM P GROUP BY ID HAVING ID < 3)", "3"
do c over .array~of("C = 3", "NOPE = 3", "ID = NOPE", "ID = 1 OR C = 3", "NOT NOPE = 1"); call no "SELECT ID AS A FROM P GROUP BY ID HAVING" c; end; call no "SELECT COUNT(*) AS A FROM P HAVING ID = 1"
call ok "CREATE TABLE K (ID INTEGER, S INTEGER)"; call ok "INSERT INTO K SELECT ID, COUNT(*) + ID FROM P GROUP BY ID HAVING ID > 1"; call is "SELECT ID AS A, S AS B FROM K", "2|3;3|4"
return
ok: .local~checks += 1; r = .db~execute(arg(1)); if r~status == .Error~SUCCESS then return; .local~fails += 1; say "FAIL" .kind":" arg(1)~left(160) "->" r~error":" r~message; return
no: .local~checks += 1; r = .db~execute(arg(1)); if r~status \== .Error~SUCCESS then return; .local~fails += 1; say "FAIL" .kind":" arg(1) "was not refused"; return
is: procedure
  .local~checks += 1; r = .db~execute(arg(1)); if r~status \== .Error~SUCCESS then t = "!"r~message; else do
    t = ""; do x over r~rows; v = x~values; w = ""; do k over .array~of("A", "B"); if \v~hasIndex(k) then iterate; y = v[k]; if y == .nil then y = "-"; w = w"|"y; end; t = t";"w~substr(2); end; t = t~substr(2); end
  if t == arg(2) then return; .local~fails += 1; say "FAIL" .kind":" arg(1) "-> [" || t || "] wanted [" || arg(2) || "]"; return
::requires "NoSQLServer.cls"
::requires "NoSQLServerDB2Personality.cls"
