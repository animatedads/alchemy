/* v094_constraints.rex - dev23: CONSTRAINT, FOREIGN KEY, CHECK and DEFAULT in CREATE TABLE, keys of several types, windows.
   Architecture: Tom Dyer ("Get a fix of as many underlying bugs which can be found in nosqlserver out please", 2 January 2027).  Code: Claude (Opus 5.6).
   usage: rexx v094_constraints.rex <folder>                                                                                                          */
parse arg work
.local~fails = 0; .local~checks = 0; do k over "a", "b", "c"; call SysMkDir work"/"k; end
.local~kind = "db2"; .local~db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work"/a"), "ANN", "S", "S"); call all
.local~kind = "plain"; .local~db = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work"/b")); call all
ignore = .SQLiteWritableDatabaseEngine~create(work"/c/t.sqlite"); .local~kind = "sqlite"; .local~db = .NoSQLServerDB2Personality~new(.SQLiteWritableDatabaseEngine~new(work"/c/t.sqlite"), "ANN", "S", "S"); call all
say .checks "checks," .fails "failed"; exit .fails > 0
all:
say "== DEFAULT:" .kind
call ok "CREATE TABLE D (ID INTEGER NOT NULL PRIMARY KEY, A DECIMAL(7, 2) DEFAULT 1.5, B VARCHAR (10) DEFAULT 'x, (''y', E INTEGER DEFAULT (3 + 4), F INTEGER DEFAULT -2, G VARCHAR(9) DEFAULT 'NOT NULL', H DATE DEFAULT CURRENT_DATE)"
call ok "INSERT INTO D (ID) VALUES (1)"; call ok "INSERT INTO D (ID, B, E) VALUES (2, DEFAULT, NULL), (3, 'DEFAULT', DEFAULT)"; call ok "INSERT INTO D (ID, E) SELECT ID + 10, 1 FROM D WHERE ID < 3"
call is "SELECT ID AS A, B AS B FROM D ORDER BY ID", "1|x, ('y;2|x, ('y;3|DEFAULT;11|x, ('y;12|x, ('y"; call is "SELECT E AS A, F AS B FROM D ORDER BY ID", "7|-2;-|-2;7|-2;1|-2;1|-2"; call is "SELECT COUNT(*) AS A FROM D WHERE A = 1.5 AND G = 'NOT NULL' AND H >= '2026-12-31'", "5"
call ok "UPDATE D SET B = 'q', E = 0"; call ok "UPDATE D SET B = DEFAULT, E = DEFAULT WHERE ID = 2"; call is "SELECT B AS A, E AS B FROM D WHERE ID < 4 ORDER BY ID", "q|0;x, ('y|7;q|0"
call ok "CREATE TABLE D2 (A INTEGER DEFAULT 5, B VARCHAR(5))"; call ok "INSERT INTO D2 DEFAULT VALUES"; call is "SELECT A AS A, B AS B FROM D2", "5|-"
say "== CHECK:" .kind
call ok "CREATE TABLE C (ID INTEGER NOT NULL PRIMARY KEY, N INTEGER CONSTRAINT CN CHECK (N BETWEEN 1 AND 9), T VARCHAR(5) CHECK (T IN ('a', ')') OR T LIKE 'z%'), CONSTRAINT CM CHECK (N <> ID))"
call ok "INSERT INTO C VALUES (1, 2, 'a'), (2, NULL, NULL), (3, 9, ')')"; do q over "INSERT INTO C VALUES (4, 10, 'a')", "INSERT INTO C VALUES (4, 4, 'a')", "INSERT INTO C VALUES (4, 5, 'b')", "INSERT INTO C VALUES (4, 5, 'z'), (5, 0, 'z')", "UPDATE C SET N = 3", "UPDATE C SET N = N + 7", "UPDATE C SET N = 1 WHERE ID = 1"; call no q; end
call is "SELECT ID AS A, N AS B FROM C ORDER BY ID", "1|2;2|-;3|9"; call ok "UPDATE C SET N = 4, T = 'zz'"; do q over "CREATE TABLE X (A INTEGER CHECK (B > 1))", "CREATE TABLE X (A INTEGER CHECK (A > (SELECT MAX(N) FROM C)))", "CREATE TABLE X (A INTEGER CHECK (A >))", "CREATE TABLE X (A INTEGER CHECK A > 1)"; call no q; end
say "== FOREIGN KEY:" .kind
call ok "CREATE TABLE P (ID INTEGER NOT NULL PRIMARY KEY, M INTEGER, CONSTRAINT PM FOREIGN KEY (M) REFERENCES P (ID))"; call ok "CREATE TABLE K (ID INTEGER NOT NULL PRIMARY KEY, P INTEGER, CONSTRAINT FK1 FOREIGN KEY (P) REFERENCES P ON DELETE CASCADE)"; call ok "CREATE TABLE G (ID INTEGER NOT NULL PRIMARY KEY, K INTEGER REFERENCES K (ID) ON DELETE SET NULL)"
call ok "INSERT INTO P VALUES (1, 1), (2, 1), (3, 2), (4, NULL)"; call ok "INSERT INTO K VALUES (1, 4), (2, 4), (3, 1)"; call ok "INSERT INTO G VALUES (1, 1), (2, 3)"
do q over "INSERT INTO P VALUES (5, 9)", "INSERT INTO K VALUES (9, 9)", "UPDATE P SET M = 9 WHERE ID = 4", "DELETE FROM P WHERE ID = 2", "UPDATE P SET ID = 8 WHERE ID = 1", "CREATE TABLE X (A INTEGER, B INTEGER, FOREIGN KEY (A, B) REFERENCES P (ID, M))", "CREATE TABLE X (A INTEGER, FOREIGN KEY (A) REFERENCES NOPE (ID))"; call no q; end
call ok "DELETE FROM P WHERE ID = 4"; call is "SELECT ID AS A, P AS B FROM K", "3|1"; call is "SELECT ID AS A, K AS B FROM G ORDER BY ID", "1|-;2|3"; call ok "DELETE FROM P WHERE ID > 1"; call is "SELECT ID AS A FROM P", "1"; call ok "DELETE FROM P"; call is "SELECT COUNT(*) AS A FROM K", "0"
if .kind \== "sqlite" then do      /* there the library looks at a key after each row */
  call ok "CREATE TABLE Q (ID INTEGER NOT NULL PRIMARY KEY)"; call ok "CREATE TABLE R (ID INTEGER NOT NULL PRIMARY KEY, Q INTEGER REFERENCES Q (ID) ON UPDATE CASCADE)"; call ok "INSERT INTO Q VALUES (1), (2), (3)"; call ok "INSERT INTO R VALUES (1, 1), (2, 2), (3, 3), (4, NULL)"
  call ok "UPDATE Q SET ID = ID + 1"; call is "SELECT ID AS A, Q AS B FROM R ORDER BY ID", "1|2;2|3;3|4;4|-"
end
call ok "CREATE TABLE S (ID INTEGER NOT NULL PRIMARY KEY, N INTEGER NOT NULL)"; call ok "INSERT INTO S VALUES (1, 1), (2, 2), (3, 3)"; call ok "UPDATE S SET ID = ID + 1"; call no "UPDATE S SET N = CASE WHEN ID = 4 THEN NULL ELSE 0 END"; call is "SELECT ID AS A, N AS B FROM S ORDER BY ID", "2|1;3|2;4|3"
say "== keys and types:" .kind
call ok "CREATE TABLE T1 (ID INTEGER, D DECIMAL(7,2), C CHAR(4), V VARCHAR(6))"; call ok "CREATE TABLE T2 (ID INTEGER, D DECIMAL(9,3), C CHAR(6), V VARCHAR(8))"; call ok "INSERT INTO T1 VALUES (1, 1, 'ab', 'x'), (2, 2.5, 'cd', 'y'), (3, NULL, NULL, NULL)"; call ok "INSERT INTO T2 VALUES (1, 1.000, 'ab', 'x'), (2, 2.50, 'cd', 'y')"
call is "SELECT A.ID AS A, B.ID AS B FROM T1 A JOIN T2 B ON A.D = B.D ORDER BY A", "1|1;2|2"; call is "SELECT A.ID AS A, B.ID AS B FROM T1 A LEFT JOIN T2 B ON A.ID = B.D ORDER BY A", "1|1;2|-;3|-"
if .kind \== "plain" then do; call is "SELECT A.ID AS A, B.ID AS B FROM T1 A JOIN T2 B ON A.C = B.C ORDER BY A", "1|1;2|2"; call is "SELECT ID AS A, D AS B FROM T1 WHERE C = 'ab    ' OR D = 2.5 ORDER BY ID", "1|1.00;2|2.50"; call no "INSERT INTO T1 (D) VALUES (123456.7)"; call no "INSERT INTO T1 (V) VALUES ('1234567')"; end
say "== texts are compared as texts:" .kind
call ok "CREATE TABLE X1 (ID INTEGER NOT NULL PRIMARY KEY, V VARCHAR(5), C CHAR(4))"; call ok "INSERT INTO X1 VALUES (1, '10', '1'), (2, '9', '1.0'), (3, 'a', ' b'), (4, ' ab', 'b')"
call is "SELECT ID AS A FROM X1 ORDER BY V", "4;1;2;3"; call is "SELECT MIN(V) AS A, MAX(C) AS B FROM X1 WHERE ID < 3", iff(.kind == "plain", "10|1.0", "10|1.0 "); call is "SELECT ID AS A FROM X1 WHERE V < '9' ORDER BY ID", "1;4"; call is "SELECT ID AS A FROM X1 WHERE V BETWEEN '1' AND '9' ORDER BY ID", "1;2"
call is "SELECT X.ID AS A, Y.ID AS B FROM X1 X JOIN X1 Y ON X.C = Y.C ORDER BY A", "1|1;2|2;3|3;4|4"; call is "SELECT ID AS A FROM X1 WHERE C > 'a' ORDER BY ID", "4"
call ok "CREATE TABLE X2 (K CHAR(4) NOT NULL PRIMARY KEY, N INTEGER)"; call ok "INSERT INTO X2 VALUES ('ab', 1)"; call ok "UPDATE X2 SET N = 2 WHERE K = 'ab'"; call is "SELECT N AS A FROM X2", "2"; call no "INSERT INTO X2 VALUES ('ab', 3)"; call no "INSERT INTO X2 VALUES ('c', 3), ('ab', 4)"; call ok "DELETE FROM X2 WHERE K = 'ab'"; call is "SELECT COUNT(*) AS A FROM X2", "0"
if .kind == "plain" then do
  .db~caselessTexts = .true; call ok "CREATE TABLE X3 (K VARCHAR(4) NOT NULL PRIMARY KEY, U VARCHAR(4) UNIQUE)"; call ok "INSERT INTO X3 VALUES ('a', 'x'), ('B', 'y'), ('c', NULL)"; do q over "INSERT INTO X3 VALUES ('A', 'q')", "INSERT INTO X3 VALUES ('d', 'X')", "INSERT INTO X3 VALUES ('d', 'w'), ('D', 'v')", "UPDATE X3 SET K = 'b' WHERE K = 'a'"; call no q; end
  call is "SELECT K AS A FROM X3 ORDER BY K", "a;B;c"; call ok "UPDATE X3 SET U = 'z' WHERE K = 'b'"; call is "SELECT U AS A FROM X3 WHERE K = 'b'", "z"; call ok "DELETE FROM X3 WHERE K = 'A'"; call is "SELECT COUNT(*) AS A FROM X3", "2"; .db~caselessTexts = .false
end
say "== what is stored comes back:" .kind
call ok "CREATE TABLE Z (ID INTEGER NOT NULL PRIMARY KEY, V VARCHAR(20))"; call ok "INSERT INTO Z VALUES (1, '""q""'), (2, '""""'), (3, ' 7 '), (4, '""a"",""b""'), (5, '007')"; call ok "INSERT INTO Z VALUES (6, '{""k"": 1}')"; call ok "UPDATE Z SET V = '""z""' WHERE ID = 2"
call is "SELECT ID AS A, V AS B FROM Z ORDER BY ID", '1|"q";2|"z";3| 7 ;4|"a","b";5|007;6|{"k": 1}'
say "== windows:" .kind
call ok "CREATE TABLE W (ID INTEGER, G VARCHAR(3), N INTEGER)"; call ok "INSERT INTO W VALUES (1, 'a', 3), (2, 'a', 1), (3, 'b', 5), (4, 'b', NULL), (5, 'b', 5)"
call is "SELECT ID AS A, SUM(N) OVER (ORDER BY ID) AS B FROM W ORDER BY ID", "1|3;2|4;3|9;4|9;5|14"; call is "SELECT ID AS A, ROW_NUMBER() OVER (PARTITION BY G ORDER BY N DESC NULLS LAST, ID) AS B FROM W ORDER BY ID", "1|1;2|2;3|1;4|3;5|2"
call is "SELECT ID AS A, COUNT(*) OVER (ORDER BY ID ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING) AS B FROM W ORDER BY ID", "1|2;2|3;3|3;4|3;5|2"; call is "SELECT ID AS A, LAG(N, 1, 0) OVER (ORDER BY ID) AS B FROM W ORDER BY ID", "1|0;2|3;3|1;4|5;5|-"
call is "SELECT ID AS A, LAST_VALUE(ID) OVER (PARTITION BY G ORDER BY ID ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING) AS B FROM W ORDER BY ID", "1|2;2|2;3|5;4|5;5|5"; call is "SELECT ID AS A, NTILE(2) OVER (ORDER BY ID) AS B FROM W ORDER BY ID", "1|1;2|1;3|1;4|2;5|2"
call is "SELECT G AS A, SUM(SUM(N)) OVER (ORDER BY G) AS B FROM W GROUP BY G ORDER BY G", "a|4;b|14"; call is "SELECT Q.A AS A FROM (SELECT ID AS A, MAX(N) OVER (PARTITION BY G) - N AS B FROM W) Q WHERE Q.B = 0 ORDER BY A", "1;3;5"
do q over "SELECT ID AS A FROM W WHERE ROW_NUMBER() OVER (ORDER BY ID) = 1", "SELECT LAG(N) OVER (PARTITION BY G) AS A FROM W", "SELECT NTILE(0) OVER (ORDER BY ID) AS A FROM W"; call no q; end
return
iff: if arg(1) then return arg(2); return arg(3)
ok: .local~checks += 1; r = .db~execute(arg(1)); if r~status == .Error~SUCCESS then return; .local~fails += 1; say "FAIL" .kind":" arg(1)~left(160) "->" r~error":" r~message; return
no: .local~checks += 1; r = .db~execute(arg(1)); if r~status \== .Error~SUCCESS then return; .local~fails += 1; say "FAIL" .kind":" arg(1) "was not refused"; return
is: procedure
  .local~checks += 1; r = .db~execute(arg(1)); if r~status \== .Error~SUCCESS then t = "!"r~message; else do
    t = ""; do x over r~rows; v = x~values; w = ""; do k over .array~of("A", "B"); if \v~hasIndex(k) then iterate; y = v[k]; if y == .nil then y = "-"; w = w"|"y; end; t = t";"w~substr(2); end; t = t~substr(2); end
  if t == arg(2) then return; .local~fails += 1; say "FAIL" .kind":" arg(1) "-> [" || t || "] wanted [" || arg(2) || "]"; return
::requires "NoSQLServer.cls"
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
