/* v094_query_tree.rex - dev22: queries read as a tree (SQLGeneralQuery).  What was answered wrongly without an error until dev21, and what was refused.
   Architecture: Tom Dyer ("Get a fix of as many underlying bugs which can be found in nosqlserver out please", 2 January 2027).  Code: Claude (Opus 5.6).
   usage: rexx v094_query_tree.rex <folder>                                                                                                          */
parse arg work
.local~fails = 0; .local~checks = 0
call SysMkDir work"/a"; call SysMkDir work"/b"
.local~kind = "db2"; .local~db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work"/a"), "ANN", "S", "S"); call all
.local~kind = "plain"; .local~db = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work"/b")); call all
say .checks "checks," .fails "failed"; exit .fails > 0
all:
call ok "CREATE TABLE A (ID INTEGER, N INTEGER, T VARCHAR(5))"; call ok "INSERT INTO A VALUES (1, 3, 'x'), (2, 5, NULL), (3, NULL, 'y')"; call ok "CREATE TABLE B (ID INTEGER, K INTEGER)"; call ok "INSERT INTO B VALUES (1, 7), (2, 9), (2, 1)"
say "== wrong without an error until dev21:" .kind
call is "SELECT P.ID AS A, Q.N AS B FROM A P, A Q WHERE P.ID = Q.ID", "1|3;2|5;3|-"; call is "SELECT P.ID AS A, Q.N AS B FROM A P, A Q WHERE Q.N = 5 ORDER BY A", "1|5;2|5;3|5"
call is "SELECT A.ID AS A, (SELECT MAX(X.N - A.N) FROM A X) AS B FROM A", "1|2;2|0;3|-"; call is "SELECT O.ID AS A FROM A O WHERE O.ID < (SELECT SUM(X.ID * O.ID) FROM A X)", "1;2;3"; call is "SELECT O.ID AS A FROM A O WHERE O.ID > (SELECT AVG(X.ID - O.ID) FROM A X)", "2;3"
call is "SELECT N AS A FROM A UNION ALL SELECT K - 6 FROM B", "3;5;-;1;3;-5"; call is "SELECT ID AS A FROM B UNION ALL SELECT ID FROM B", "1;2;2;1;2;2"; call is "SELECT ID AS A FROM B UNION SELECT ID + 1 FROM A", "1;2;3;4"
do q over .array~of("SELECT SUM(NOSUCH) AS A FROM A GROUP BY ID", "SELECT NOPE AS A, COUNT(*) AS B FROM A GROUP BY ID", "SELECT A.ID AS A, B.NOPE AS B FROM A JOIN B ON A.ID = B.ID", "SELECT COUNT(*) AS A FROM A WHERE NOPE = 1", "SELECT P.ID AS A, Q.ID AS B FROM A P, A Q WHERE P.ID = NOPE"); call no q; end
say "== refused until dev21:" .kind
call is "SELECT ID AS A FROM A WHERE N + 1 IS NULL", "3"; call is "SELECT ID AS A FROM A WHERE NULL IS NULL AND 5 IS NOT NULL", "1;2;3"; call is "SELECT ID AS A FROM A WHERE N > 3.5", "2"; call is "SELECT COUNT(DISTINCT ID) AS A FROM B WHERE K IN (1, 7.0)", "2"; call is "SELECT ID AS A FROM A WHERE COALESCE(N, 0) = 0", "3"
call is "SELECT ID AS A, MAX(K + 1) AS B FROM B GROUP BY ID ORDER BY 1 DESC", "2|10;1|8"; call is "SELECT MIN(K * 2) AS A, 10 - SUM(K) AS B FROM B", "2|-7"; call is "SELECT ID AS A FROM B GROUP BY ID HAVING MAX(K - 1) IN (6, 9)", "1"; call is "SELECT K * 2 AS A FROM B ORDER BY K * -1", "18;14;2"; call is "SELECT ID AS A, N AS B FROM A ORDER BY 2 DESC, 1", "2|5;1|3;3|-"
call is "SELECT Q.X AS A, B.K AS B FROM (SELECT ID AS X, COUNT(*) AS C FROM A GROUP BY ID) Q LEFT JOIN B ON B.ID = Q.X AND B.K > 1", "1|7;2|9;3|-"; call is "SELECT A.ID AS A, Q.S AS B FROM A JOIN (SELECT ID, SUM(K) AS S FROM B GROUP BY ID) Q ON Q.ID = A.ID WHERE Q.S > A.N", "1|7;2|10"
call is "SELECT A.ID AS A, B.K AS B FROM A FULL JOIN B ON A.ID = B.ID AND B.K > 5", "1|7;2|9;3|-;-|1"; call is "SELECT A.ID AS A, K AS B FROM A JOIN B USING (ID) WHERE K < 9", "1|7;2|1"
call is "SELECT ID AS A FROM A WHERE EXISTS (SELECT 1 FROM B WHERE B.ID = A.ID AND B.K > 7) OR T = 'y'", "2;3"; call is "SELECT ID AS A FROM A WHERE N = (SELECT MAX(K) FROM B WHERE B.ID = A.ID) OR NOT EXISTS (SELECT 1 FROM B WHERE B.ID = A.ID)", "3"; call is "SELECT ID AS A FROM A WHERE N < ALL (SELECT K FROM B WHERE B.ID = A.ID)", "1;3"; call is "SELECT ID AS A FROM A WHERE N = ANY (SELECT K - 4 FROM B WHERE B.ID >= A.ID)", "1;2"
call is "SELECT CASE WHEN ID > 1 THEN CASE WHEN N IS NULL THEN 0 ELSE 1 END ELSE 2 END AS A FROM A", "2;1;0"; call is "SELECT ID AS A FROM A WHERE N >= CASE WHEN ID = 1 THEN 4 ELSE 5 END", "2"; call is "SELECT ID AS A FROM A WHERE T LIKE '!x' ESCAPE '!'", "1"
call is "SELECT ID AS A FROM A EXCEPT SELECT ID FROM B UNION ALL SELECT K FROM B WHERE K > 8", "3;9"; call is "SELECT ID AS A FROM A INTERSECT SELECT ID FROM B UNION SELECT 7 FROM B", "1;2;7"; call is "SELECT ID AS A FROM B EXCEPT ALL SELECT ID FROM A", "2"; call is "SELECT ID AS A FROM A WHERE ID IN (SELECT ID FROM B UNION SELECT 3 FROM B) AND N IS NULL", "3"
call is "SELECT ID AS A, (SELECT COUNT(*) FROM B WHERE B.ID = A.ID) + 1 AS B FROM A WHERE ID IN (SELECT X.ID FROM B X WHERE X.K > A.N)", "1|2;2|3"
do q over .array~of("SELECT ID AS A FROM A WHERE N = (SELECT K FROM B)", "SELECT ID AS A, N AS B FROM A GROUP BY ID", "SELECT ID AS A FROM A WHERE ID IN (SELECT ID, K FROM B)", "SELECT ID AS A FROM A UNION SELECT ID, K FROM B", "SELECT DISTINCT ID AS A FROM A ORDER BY N + 1", "SELECT ID AS A FROM A WHERE N LIKE", "SELECT ID AS A FROM A ORDER BY 3", "SELECT ID AS A FROM A WHERE SUM(N) > 1"); call no q; end
say "== UPDATE, DELETE, INSERT:" .kind
call ok "UPDATE A SET N = (SELECT MAX(X.ID * 10 + A.ID) FROM A X) WHERE A.T IS NOT NULL"; call is "SELECT ID AS A, N AS B FROM A", "1|31;2|5;3|33"; call ok "UPDATE A Q SET (N, T) = (SELECT X.ID, 'q' FROM A X WHERE X.ID = Q.ID + 1)"; call is "SELECT N AS A, T AS B FROM A", "2|q;3|q;-|-"
call ok "UPDATE A SET N = CASE WHEN N IS NULL THEN 1 ELSE N + 1 END, T = 'z' WHERE N + 1 IS NULL OR N = 2"; call is "SELECT N AS A, T AS B FROM A", "3|z;3|q;1|z"; call ok "INSERT INTO A SELECT ID + 10, MAX(K + 1), 'n' FROM B GROUP BY ID"; call is "SELECT ID AS A, N AS B FROM A WHERE ID > 9", "11|8;12|10"
call ok "DELETE FROM A WHERE EXISTS (SELECT 1 FROM A X WHERE X.ID > A.ID) AND N + 1 IS NOT NULL AND ID < 12"; call is "SELECT ID AS A FROM A", "12"; call no "UPDATE A SET N = 1, NOPE = (SELECT 1 FROM B)"; call no "DELETE FROM A WHERE NOPE = 1 OR N + 1 IS NULL"; call no "UPDATE A SET N = (SELECT K FROM B)"; call is "SELECT ID AS A, N AS B FROM A", "12|10"
say "== equal texts:" .kind
call ok "CREATE TABLE G (ID INTEGER, V VARCHAR(5), D DECIMAL(5,2))"; call ok "INSERT INTO G VALUES (1, 'ab', 1), (2, 'ab  ', 1.00), (3, 'AB', 2)"; n = "2;1"; m = "2"; if .kind == "plain" then do; n = "1;1;1"; m = "3"; end
call is "SELECT COUNT(*) AS A FROM G GROUP BY V", n; call is "SELECT COUNT(DISTINCT V) AS A FROM G", m; call is "SELECT COUNT(*) AS A FROM (SELECT DISTINCT V FROM G) Q", m; call is "SELECT COUNT(*) AS A FROM (SELECT V FROM G UNION SELECT V FROM G) Q", m; call is "SELECT COUNT(DISTINCT D) AS A FROM G", "2"; call is "SELECT COUNT(*) AS A FROM G GROUP BY D", "2;1"; call is "SELECT COUNT(*) AS A FROM (SELECT DISTINCT D FROM G) Q", "2"
if .kind == "plain" then do; .db~caselessTexts = .true; call ok "CREATE TABLE H (V VARCHAR(5))"; call ok "INSERT INTO H VALUES ('ab'), ('AB'), ('x')"; call is "SELECT COUNT(*) AS A FROM H GROUP BY V", "2;1"; call is "SELECT COUNT(DISTINCT V) AS A FROM H", "2"; call is "WITH Q AS (SELECT V FROM H) SELECT COUNT(*) AS A FROM Q WHERE V || 'c' = 'ABC'", "2"; .db~caselessTexts = .false; end
call is "SELECT A.ID AS A, B.K AS B FROM A JOIN B ON B.K > 8 AND 'a JOIN b ON x' <> 'FROM' WHERE ' WHERE ' <> 'x'", "12|9"
say "== the order of the columns:" .kind
call names "SELECT T AS B, ID AS A FROM A", "B A"; call names "SELECT T AS Z, ID AS A, COUNT(*) AS M FROM A GROUP BY T, ID", "Z A M"; call names "SELECT T AS Z, MAX(ID + 1) AS A FROM A GROUP BY T", "Z A"; call names "SELECT ID AS Z FROM A UNION SELECT K FROM B", "Z"; call names "SELECT X.ID AS Z, Y.ID AS A FROM A X JOIN A Y ON X.ID = Y.ID", "Z A"
say "== many rows:" .kind
call ok "CREATE TABLE L (ID INTEGER, R INTEGER)"; do b = 0 to 3; t = ""; do i = 1 to 200; t ||= ", (" || b * 200 + i || ", " || (b * 200 + i) * 7 // 800 + 1 || ")"; end; call ok "INSERT INTO L VALUES" t~substr(3); end
ignore = time("R"); call is "SELECT COUNT(*) AS A FROM L WHERE EXISTS (SELECT 1 FROM L X WHERE X.R = L.ID AND X.ID > 700)", "100"; call is "SELECT COUNT(*) AS A FROM L P, L Q WHERE P.ID = Q.R", "800"; took = time("E"); .local~checks += 1; if took > 20 then do; .local~fails += 1; say "FAIL" .kind": a subquery that reads the row around it took" took "seconds for 800 rows"; end
return
ok: .local~checks += 1; r = .db~execute(arg(1)); if r~status == .Error~SUCCESS then return; .local~fails += 1; say "FAIL" .kind":" arg(1)~left(160) "->" r~error":" r~message; return
no: .local~checks += 1; r = .db~execute(arg(1)); if r~status \== .Error~SUCCESS then return; .local~fails += 1; say "FAIL" .kind":" arg(1) "was not refused"; return
names: .local~checks += 1; r = .db~execute(arg(1)); w = "none"; if r~columnNames \== .nil then w = r~columnNames~makeString("L", " "); if w == arg(2) then return; .local~fails += 1; say "FAIL" .kind":" arg(1) "names" w; return
is: procedure
  .local~checks += 1; r = .db~execute(arg(1)); if r~status \== .Error~SUCCESS then t = "!"r~message; else do
    t = ""; do x over r~rows; v = x~values; w = ""; do k over .array~of("A", "B"); if \v~hasIndex(k) then iterate; y = v[k]; if y == .nil then y = "-"; w = w"|"y; end; t = t";"w~substr(2); end; t = t~substr(2); end
  if t == arg(2) then return; .local~fails += 1; say "FAIL" .kind":" arg(1) "-> [" || t || "] wanted [" || arg(2) || "]"; return
::requires "NoSQLServer.cls"
::requires "NoSQLServerDB2Personality.cls"
