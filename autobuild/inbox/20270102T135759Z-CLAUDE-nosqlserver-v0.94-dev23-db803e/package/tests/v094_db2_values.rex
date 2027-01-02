/* v094_db2_values.rex - the Db2 flavour (dev17): a VARCHAR compares without the blanks at its end, also in a join;
   DECIMAL(p,s) keeps p and s; VALUES is a statement.
   Architecture: Tom Dyer ("Continue", 31 December 2026).  Code: Claude (Fable 5.2).
   What Db2 does is the measure: texts of different lengths are compared as if the shorter were filled with blanks;
   a number with too many digits before the point is SQLSTATE 22003, and digits behind the point beyond s are cut.
   usage: rexx v094_db2_values.rex <folder>                                                                          */
parse arg work
fails = 0; checks = 0; kind = "file"
db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work), "ANN", "SHOP", "SHOP")
say "== VARCHAR compares without the blanks at its end"
call ok "CREATE TABLE A (K INTEGER NOT NULL PRIMARY KEY, V VARCHAR(8), C CHAR(4))"; call ok "CREATE TABLE B (K INTEGER NOT NULL PRIMARY KEY, W VARCHAR(8))"
call ok "INSERT INTO A VALUES(1, 'AB', 'AB')"; call ok "INSERT INTO A VALUES(2, 'AB  ', 'CD')"; call ok "INSERT INTO A VALUES(3, 'EF', 'EF')"
call ok "INSERT INTO B VALUES(1, 'AB ')"; call ok "INSERT INTO B VALUES(2, 'CD')"; call ok "INSERT INTO B VALUES(3, 'ZZ')"
call is "SELECT COUNT(*) FROM A WHERE V = 'AB'", 2, "AB finds AB and AB with two blanks"; call is "SELECT COUNT(*) FROM A WHERE V = 'AB      '", 2, "and so does AB with six"; call is "SELECT COUNT(*) FROM A WHERE 'AB ' = V", 2, "the text on the left"
call is "SELECT COUNT(*) FROM A WHERE V <> 'AB'", 1, "not equal"; call is "SELECT COUNT(*) FROM A WHERE V = ' AB'", 0, "a blank in front counts"; call is "SELECT COUNT(*) FROM A WHERE V IN ('AB ', 'ZZ')", 2, "IN"
call is "SELECT LENGTH(V) FROM A WHERE K = 2", 4, "the blanks are kept: LENGTH is 4"; call is "SELECT V || '!' FROM A WHERE K = 2", "AB  !", "and they are in an expression"; call is "SELECT COUNT(*) FROM A WHERE V LIKE 'AB'", 1, "LIKE sees them, as in Db2"
call is "SELECT COUNT(*) FROM A WHERE V = C", 2, "VARCHAR and CHAR of one row"; call is "SELECT COUNT(*) FROM A WHERE V IN (SELECT W FROM B)", 2, "IN with a subquery"
call ok "UPDATE A SET C = 'hit' WHERE V = 'AB   '"; call is "SELECT COUNT(*) FROM A WHERE C = 'hit'", 2, "in the WHERE of UPDATE"; call ok "UPDATE A SET C = V WHERE K < 3"
say "== joins"
call rows "SELECT A.K, B.K FROM A JOIN B ON A.V = B.W", 2, "JOIN: AB, AB with two blanks and AB with one are one key"; call rows "SELECT A.K, B.K FROM A, B WHERE A.V = B.W", 2, "the same with a comma"
call rows "SELECT A.K, B.K FROM A JOIN B ON A.V = B.W WHERE A.K > 1", 1, "with a WHERE on one side"; call rows "SELECT A.K, B.K FROM A INNER JOIN B ON A.C = B.W", 2, "CHAR(4) joined to VARCHAR"
r = db~execute("SELECT A.K, B.K FROM A LEFT JOIN B ON A.V = B.W"); n = 0; if r~status == .Error~SUCCESS then do row over r~rows; if row~values["B.K"] \== .nil then n += 1; end
call check r~status == .Error~SUCCESS & r~rows~items = 3 & n = 2, "LEFT JOIN: three rows, two with a partner:" r~rows~items n r~message
call ok "INSERT INTO B VALUES(4, 'AB')"; call rows "SELECT A.K, B.K FROM A JOIN B ON A.V = B.W", 4, "after a change the join is right again (no old map)"
say "== a table without the Db2 flavour compares as before"
plain = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work)); r = plain~execute("CREATE TABLE PL (V VARCHAR(8), N INTEGER)"); r = plain~execute("INSERT INTO PL VALUES('AB  ', 1)")
r = plain~execute("SELECT N FROM PL WHERE V = 'AB'"); call check r~status == .Error~SUCCESS & r~rows~items = 0, "made by the plain SQL layer: exact"; r = db~execute("SELECT N FROM PL WHERE V = 'AB'"); call check r~rows~items = 0, "and it stays so when Db2 reads it (the table says how it compares)"
r = plain~execute("SELECT K FROM A WHERE V = 'AB'"); call check r~rows~items = 2, "a table of the Db2 flavour compares its way from the plain layer too:" r~rows~items
say "== DECIMAL(p,s)"
call ok "CREATE TABLE D (K INTEGER NOT NULL PRIMARY KEY, P DECIMAL(5,2), Q DEC(3), R NUMERIC(4,4), S DECIMAL)"
call ok "INSERT INTO D VALUES(1, 1.5, 7, 0.5, 123456789.123456789)"; call is "SELECT P FROM D WHERE K = 1", "1.50", "kept with two digits behind the point"; call is "SELECT Q FROM D WHERE K = 1", "7", "DEC(3) has none"; call is "SELECT R FROM D WHERE K = 1", "0.5000", "NUMERIC(4,4)"; call is "SELECT S FROM D WHERE K = 1", "123456789.123456789", "DECIMAL alone keeps any number, as before"
call ok "INSERT INTO D VALUES(2, 1.239, 7.9, 0.12349, 1)"; call is "SELECT P FROM D WHERE K = 2", "1.23", "digits beyond the scale are cut, not rounded"; call is "SELECT Q FROM D WHERE K = 2", "7", "7.9 in DEC(3) is 7"; call is "SELECT R FROM D WHERE K = 2", "0.1234", "four of five"
call ok "INSERT INTO D VALUES(3, 999.99, 999, 0.9999, 1)"; call ok "INSERT INTO D VALUES(4, -999.999, -999, -0.00001, 1)"; call is "SELECT P FROM D WHERE K = 4", "-999.99", "negative"; call is "SELECT R FROM D WHERE K = 4", "0.0000", "no minus before zero"
call no "INSERT INTO D VALUES(5, 1000, 1, 0, 1)", "CONSTRAINT", "four digits before the point in DECIMAL(5,2)"; r = db~execute("INSERT INTO D VALUES(5, 1000, 1, 0, 1)"); call check r~message~pos("P") > 0 & r~message~pos("DECIMAL(5,2)") > 0, "the message names the column and its type:" r~message
call no "INSERT INTO D VALUES(5, 1, 1000, 0, 1)", "CONSTRAINT", "1000 in DEC(3)"; call no "INSERT INTO D VALUES(5, 1, 1, 1, 1)", "CONSTRAINT", "1 in NUMERIC(4,4)"; call no "INSERT INTO D VALUES(5, 1E3, 1, 0, 1)", "CONSTRAINT", "1E3 in DECIMAL(5,2)"; call is "SELECT COUNT(*) FROM D", 4, "none of them is there"
call ok "INSERT INTO D VALUES(6, 1E2, 1, 0, 1)"; call is "SELECT P FROM D WHERE K = 6", "100.00", "1E2 is 100.00"; call ok "INSERT INTO D VALUES(7, NULL, NULL, NULL, NULL)"; call is "SELECT P FROM D WHERE K = 7", .nil, "NULL stays NULL"
call no "UPDATE D SET P = P * 1000 WHERE K = 1", "CONSTRAINT", "a computed number that is too large"; call is "SELECT P FROM D WHERE K = 1", "1.50", "nothing is changed"; call ok "UPDATE D SET P = P / 3 WHERE K = 1"; call is "SELECT P FROM D WHERE K = 1", "0.50", "a computed number is cut to the scale"
call no "UPDATE D SET P = 12345 WHERE K = 1", "CONSTRAINT", "a written number that is too large"; call is "SELECT COUNT(*) FROM D WHERE P = 0.5", 1, "0.50 is 0.5"; call is "SELECT COUNT(*) FROM D WHERE P = 100", 1, "100.00 is 100"
call ok "CREATE TABLE D2 (K INTEGER, P DECIMAL(3,1))"; call no "INSERT INTO D2 SELECT K, P FROM D WHERE K = 3", "CONSTRAINT", "INSERT from SELECT: 999.99 in DECIMAL(3,1)"; call ok "INSERT INTO D2 SELECT K, P FROM D WHERE K = 2"; call is "SELECT P FROM D2", "1.2", "and 1.23 becomes 1.2"
call no "CREATE TABLE D3 (P DECIMAL(3,5))", "SQLPARSEERROR", "a scale above the precision"
db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work), "EVE", "SHOP", "SHOP"); call no "INSERT INTO D VALUES(8, 1000, 1, 0, 1)", "CONSTRAINT", "another engine on the same folder knows DECIMAL(5,2)"; call is "SELECT COUNT(*) FROM A WHERE V = 'AB'", 2, "and how the VARCHAR compares"
plain = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work)); r = plain~execute("INSERT INTO D VALUES(9, 123456.789, 1, 0, 1)"); call check r~status == .Error~SUCCESS, "the plain SQL layer does not refuse, as before:" r~message; r = db~execute("DELETE FROM D WHERE K = 9")
say "== VALUES"
call is "VALUES 1", 1, "one number"; call is "VALUES 1 + 2", 3, "arithmetic"; call is "VALUES 'A' || 'B'", "AB", "texts joined"; call is "VALUES UPPER('x')", "X", "a function"; call is "VALUES (1 + 2) * 3", 9, "parentheses that are no row"; call is "VALUES NULL", .nil, "NULL"; call is "VALUES ('it''s')", "it's", "a quote in a text"
r = db~execute("VALUES (1, 'a,b')"); v = r~rows[1]~values; call check r~rows~items = 1 & v["1"] = 1 & v["2"] == "a,b", "one row of two, named 1 and 2"
r = db~execute("VALUES 5, 'x'"); v = r~rows[1]~values; call check r~rows~items = 1 & v["1"] = 5 & v["2"] == "x", "the same without parentheses"
r = db~execute("VALUES (1, 'A'), (2, UPPER('b')), (3, USER)"); call check r~status == .Error~SUCCESS & r~rows~items = 3 & r~rows[2]~values["2"] == "B" & r~rows[3]~values["2"] == "EVE", "three rows, a function and a register in them:" r~message
r = db~execute("VALUES (USER, LENGTH('abc'))"); v = r~rows[1]~values; call check v["1"] == "EVE" & v["2"] = 3, "a register beside another value"
r = db~execute("VALUES CURRENT DATE"); call check r~status == .Error~SUCCESS & r~rows~items = 1, "VALUES CURRENT DATE, as before"; r = db~execute("SELECT USER AS U, 1 AS ONE FROM SYSIBM.SYSDUMMY1"); v = r~rows[1]~values; call check v["U"] == "EVE" & v["ONE"] = 1, "SELECT register AS name, another item (the name took the rest of the list)"
call no "VALUES (1, 2), (3)", "SQLPARSEERROR", "rows of different widths"; call no "VALUES NOSUCH(1)", "SQLPARSEERROR", "what cannot be computed"; call no "VALUES (1,)", "SQLPARSEERROR", "an empty value"
call ok "INSERT INTO B VALUES(9, 'still')"; call is "SELECT W FROM B WHERE K = 9", "still", "INSERT ... VALUES is not touched"
say checks "checks," fails "failed"
exit fails > 0
rows: checks += 1; r = db~execute(arg(1)); if r~status == .Error~SUCCESS then if r~rows~items = arg(2) then return; fails += 1; say "FAIL" kind":" arg(3)":" arg(1) "->" r~rows~items "rows" r~message; return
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
