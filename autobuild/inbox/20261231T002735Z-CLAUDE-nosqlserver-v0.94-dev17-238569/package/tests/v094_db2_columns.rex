/* v094_db2_columns.rex - the Db2 flavour: columns with a length, CHAR, DEC, expressions in SELECT, INSERT from SELECT,
   special registers in every statement (dev15).
   Architecture: Tom Dyer, who ordered it on 30 December 2026.  Code: Claude (Fable 5.2).
   What Db2 does is the measure: a text too long for its column is SQLSTATE 22001; blanks at the end do not count;
   CHAR(n) is always n characters and compares without the blanks at its end.
   usage: rexx v094_db2_columns.rex <folder>                                                                         */
parse arg work
fails = 0; checks = 0; kind = "file"
db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work), "ANN", "SHOP", "SHOP")
say "== lengths"
call ok "CREATE TABLE P (NAME VARCHAR(5), WIDE VARCHAR(8), N INTEGER NOT NULL, PRIMARY KEY (N))"
call no "INSERT INTO P VALUES('ABCDEF', 'Y', 1)", "CONSTRAINT", "six in VARCHAR(5)"; r = db~execute("INSERT INTO P VALUES('ABCDEF', 'Y', 1)"); call check r~message~pos("NAME") > 0 & r~message~pos("6") > 0 & r~message~pos("5") > 0, "the message names the column and both lengths:" r~message
call is "SELECT COUNT(*) FROM P", 0, "nothing is there"
call ok "INSERT INTO P VALUES('ABCDE', 'Y', 1)"; call ok "INSERT INTO P VALUES('AB      ', 'Z', 2)"; call is "SELECT NAME FROM P WHERE N = 2", "AB   ", "blanks at the end are cut to the length, not refused"
call no "INSERT INTO P VALUES('A', 'B', 3), ('TOOLONG', 'B', 4)", "CONSTRAINT", "the second of two rows"; call is "SELECT COUNT(*) FROM P", 2, "and the first is not there either"
call no "UPDATE P SET NAME = 'LONGER' WHERE N = 1", "CONSTRAINT", "UPDATE with a written text"; call no "UPDATE P SET NAME = NAME || 'X' WHERE N = 1", "CONSTRAINT", "UPDATE with a computed text"; call is "SELECT NAME FROM P WHERE N = 1", "ABCDE", "nothing is changed"
call no "UPDATE P SET NAME = TRIM(NAME) || 'XYZ'", "CONSTRAINT", "one row of two is too long"; call is "SELECT NAME FROM P WHERE N = 2", "AB   ", "then no row is changed"
call ok "UPDATE P SET WIDE = WIDE || '123456'"; call is "SELECT WIDE FROM P WHERE N = 1", "Y123456", "what fits is taken"
call ok "CREATE TABLE NOLEN (T VARCHAR, U TEXT)"; call ok "INSERT INTO NOLEN VALUES('" || copies("x", 300) || "', 'y')"; call is "SELECT CHAR_LENGTH(T) FROM NOLEN", 300, "VARCHAR without a length has none"
say "== CHAR"
call ok "CREATE TABLE C (A CHAR(5), B CHARACTER(3), D DEC(5,2), E NUMERIC(3), F CHAR, G CHAR VARYING(4), K INTEGER NOT NULL, PRIMARY KEY (K))"
call ok "INSERT INTO C VALUES('ab', 'x', 1.5, 7, 'q', 'v', 1)"
call is "SELECT A FROM C WHERE K = 1", "ab   ", "CHAR(5) is five characters"; call is "SELECT B FROM C WHERE K = 1", "x  ", "CHARACTER(3) three"; call is "SELECT F FROM C WHERE K = 1", "q", "CHAR is CHAR(1)"; call is "SELECT G FROM C WHERE K = 1", "v", "CHAR VARYING is VARCHAR"
call is "SELECT D FROM C WHERE K = 1", "1.50", "DEC(5,2) is a number with two digits behind the point (dev17)"; call is "SELECT E FROM C WHERE K = 1", "7", "NUMERIC(3) too"
call is "SELECT K FROM C WHERE A = 'ab'", 1, "CHAR compares without the blanks at its end"; call is "SELECT K FROM C WHERE A = 'ab   '", 1, "and with them"; call is "SELECT COUNT(*) FROM C WHERE A = 'ab x'", 0, "but not with another text"
call is "SELECT LENGTH(A) FROM C WHERE K = 1", 5, "LENGTH of CHAR(5) is 5"; call is "SELECT A || '!' FROM C WHERE K = 1", "ab   !", "in an expression it has its blanks"
call no "INSERT INTO C VALUES('abcdef', 'x', 1, 1, 'q', 'v', 2)", "CONSTRAINT", "six in CHAR(5)"; call no "INSERT INTO C VALUES('a', 'x', 1, 1, 'qq', 'v', 2)", "CONSTRAINT", "two in CHAR"; call no "INSERT INTO C VALUES('a', 'x', 1, 1, 'q', 'vvvvv', 2)", "CONSTRAINT", "five in CHAR VARYING(4)"
call ok "UPDATE C SET A = 'z' WHERE K = 1"; call is "SELECT A FROM C WHERE K = 1", "z    ", "UPDATE fills too"; call ok "UPDATE C SET A = TRIM(A) || 'y' WHERE K = 1"; call is "SELECT A FROM C WHERE K = 1", "zy   ", "also what is computed"
call ok "INSERT INTO C VALUES(NULL, NULL, NULL, NULL, NULL, NULL, 3)"; call is "SELECT A FROM C WHERE K = 3", .nil, "NULL is not filled"
say "== the lengths are kept in the table's file"
db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work), "EVE", "SHOP", "SHOP")
call no "INSERT INTO P VALUES('ABCDEF', 'Y', 9)", "CONSTRAINT", "another engine on the same folder knows VARCHAR(5)"; call ok "INSERT INTO C VALUES('n', 'n', 1, 1, 'n', 'n', 4)"; call is "SELECT A FROM C WHERE K = 4", "n    ", "and CHAR(5)"
say "== without the Db2 flavour nothing is refused, as before"
plain = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work)); r = plain~execute("INSERT INTO P VALUES('ABCDEFGH', 'Y', 50)"); call check r~status == .Error~SUCCESS, "the plain SQL layer keeps eight in VARCHAR(5):" r~message; r = db~execute("DELETE FROM P WHERE N = 50")
say "== expressions in SELECT"
call is "SELECT NAME || WIDE FROM P WHERE N = 1", "ABCDEY123456", "texts joined, without AS"; call is "SELECT N + 1 FROM P WHERE N = 1", 2, "arithmetic, without AS"; call is "SELECT CONCAT(NAME, WIDE) FROM P WHERE N = 1", "ABCDEY123456", "any function, without AS"
call is "SELECT NAME || WIDE AS X FROM P WHERE N = 1", "ABCDEY123456", "with AS"; r = db~execute("SELECT NAME SHORT FROM P WHERE N = 1"); call check r~status == .Error~SUCCESS & r~rows[1]~values["SHORT"] == "ABCDE", "a name behind the item without AS"
r = db~execute("SELECT CAST(N AS VARCHAR) || '!' AS T, UPPER(WIDE) U, N FROM P WHERE N = 1"); v = r~rows[1]~values; call check v["T"] == "1!" & v["U"] == "Y123456" & v["N"] = 1, "CAST(.. AS ..) inside an item is not its name"
call is "SELECT 'a b' FROM P WHERE N = 1", "a b", "a quoted text with a blank"
say "== INSERT from SELECT"
call ok "CREATE TABLE Q (NAME VARCHAR(5), N INTEGER)"
r = db~execute("INSERT INTO Q SELECT NAME, N FROM P"); call check r~status == .Error~SUCCESS & r~affectedRows = 2, "all rows:" r~affectedRows r~message; call is "SELECT NAME FROM Q WHERE N = 1", "ABCDE", "in their columns"
call ok "INSERT INTO Q (N, NAME) SELECT N + 10, TRIM(NAME) || '!' FROM P WHERE N = 2"; call is "SELECT NAME FROM Q WHERE N = 12", "AB!", "columns named, values computed"
call ok "CREATE TABLE P2 (NAME VARCHAR(5), WIDE VARCHAR(8), N INTEGER NOT NULL, PRIMARY KEY (N))"; r = db~execute("INSERT INTO P2 SELECT * FROM P"); call check r~status == .Error~SUCCESS & r~affectedRows = 2, "SELECT *:" r~message; call is "SELECT WIDE FROM P2 WHERE N = 1", "Y123456", "the columns in their order"
call no "INSERT INTO Q SELECT WIDE, N FROM P", "CONSTRAINT", "a row of the SELECT is too long"; call is "SELECT COUNT(*) FROM Q", 3, "and no row is taken"
call no "INSERT INTO Q SELECT N FROM P", "SQLPARSEERROR", "one value for two columns"; r = db~execute("INSERT INTO Q SELECT NAME, N FROM P WHERE N = 99"); call check r~status == .Error~SUCCESS & r~affectedRows = 0, "no rows is no error"
call no "INSERT INTO P2 SELECT * FROM P", "CONSTRAINT", "the same keys again"
say "== special registers"
r = db~execute("SELECT USER, N FROM P WHERE N = 1"); call check r~status == .Error~SUCCESS & r~rows[1]~values["USER"] == "EVE", "USER beside a column in SELECT"
call ok "INSERT INTO Q VALUES(USER, 77)"; call is "SELECT N FROM Q WHERE NAME = USER", 77, "in WHERE of SELECT"; call ok "UPDATE Q SET N = 78 WHERE NAME = CURRENT USER"; call is "SELECT N FROM Q WHERE NAME = 'EVE'", 78, "in WHERE of UPDATE"
call ok "DELETE FROM Q WHERE NAME = SESSION_USER"; call is "SELECT COUNT(*) FROM Q WHERE NAME = 'EVE'", 0, "in WHERE of DELETE"
call ok "INSERT INTO Q SELECT USER, N + 100 FROM P WHERE N = 1"; call is "SELECT NAME FROM Q WHERE N = 101", "EVE", "in the SELECT of an INSERT"
call ok "INSERT INTO Q VALUES('USER', 80)"; call is "SELECT N FROM Q WHERE NAME = 'USER'", 80, "a quoted USER is a text, in INSERT and in WHERE"
say "== comparing (dev16)"
call ok "CREATE TABLE CH (C CHAR(5), V VARCHAR(5), W VARCHAR(5), N INTEGER)"; call ok "INSERT INTO CH VALUES('AB', 'AB', 'AB', 1)"; call ok "INSERT INTO CH VALUES('CD', 'XY', 'XY', 2)"
call is "SELECT N FROM CH WHERE C = V", 1, "a column and a column of one table (it said: TABLEDEFINITION does not understand RESOLVE)"; call is "SELECT N FROM CH WHERE V = C", 1, "VARCHAR and CHAR, either way"; call is "SELECT N FROM CH WHERE V = W AND N = 2", 2, "two VARCHAR"
call is "SELECT COUNT(*) FROM CH WHERE C <> V", 1, "and not equal"; call is "SELECT N FROM CH WHERE 'AB' = C", 1, "the text on the left of a CHAR"; call is "SELECT N FROM CH WHERE C || 'x' = 'AB   x'", 1, "an expression has the blanks"
call is "SELECT N FROM CH WHERE TRIM(C) = V", 1, "TRIM in WHERE"; call is "SELECT N FROM CH WHERE CONCAT(V, W) = 'XYXY'", 2, "CONCAT in WHERE"; call is "SELECT N FROM CH WHERE LENGTH(C) = 5 AND N = 2", 2, "LENGTH in WHERE"
call is "SELECT N FROM CH WHERE LEFT(V, 1) = 'X'", 2, "LEFT in WHERE"; call is "SELECT N FROM CH WHERE RIGHT(RTRIM(C), 1) = 'D'", 2, "RIGHT and RTRIM in WHERE"; call is "SELECT COUNT(*) FROM CH WHERE C LIKE 'AB'", 0, "LIKE sees the blanks of a CHAR, as in Db2"; call is "SELECT N FROM CH WHERE C LIKE 'AB%'", 1, "LIKE with %"
call ok "UPDATE CH SET W = 'same' WHERE C = V"; call is "SELECT W FROM CH WHERE N = 1", "same", "column = column in the WHERE of UPDATE"; call ok "DELETE FROM CH WHERE TRIM(C) = V"; call is "SELECT COUNT(*) FROM CH", 1, "and of DELETE"
say checks "checks," fails "failed"
exit fails > 0
ok: checks += 1; r = db~execute(arg(1)); if r~status == .Error~SUCCESS then return; fails += 1; say "FAIL" kind":" arg(1)~left(120) "->" r~error":" r~message; return
no: checks += 1; r = db~execute(arg(1)); if r~status \== .Error~SUCCESS then if r~error~string == arg(2) then return; fails += 1; say "FAIL" kind":" arg(3)":" arg(1) "->" r~status r~error r~message; return
is: checks += 1; r = db~execute(arg(1)); v = val(r); if arg(2) == .nil then good = v == .nil; else if v == .nil then good = .false; else good = v~string == arg(2)~string
  if good then return; fails += 1; if v == .nil then v = "<null>"; say "FAIL" kind":" arg(3)":" arg(1) "-> [" || v || "] (wanted [" || arg(2) || "])"; if r~status \== .Error~SUCCESS then say "     " r~error r~message; return
check: checks += 1; if arg(1) then return; fails += 1; say "FAIL" kind":" arg(2); return
val: procedure
  use arg r
  if r~status \== .Error~SUCCESS then return .nil; if r~rows~items = 0 then return .nil
  row = r~rows[1]; vs = row~values; do k over vs; return vs[k]; end; return .nil
::requires "NoSQLServer.cls"
::requires "NoSQLServerDB2Personality.cls"
