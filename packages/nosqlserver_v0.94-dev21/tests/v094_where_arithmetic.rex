/* v094_where_arithmetic.rex - dev19: arithmetic in a predicate, and text columns that compare without regard to case.
   Architecture: Tom Dyer ("Continue", 31 December 2026).  Code: Claude (Fable 5.2).
   Both were asked for by the SQL Server front (mssqlshim): WHERE Qty * Price > 100, and 'ann' = 'Ann'.
   usage: rexx v094_where_arithmetic.rex <folder>                                                                  */
parse arg work
fails = 0; checks = 0; kind = "file"
db = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work))
say "== + - * / in a predicate"
call ok "CREATE TABLE Z (ID INTEGER NOT NULL PRIMARY KEY, QTY INTEGER, PRICE DECIMAL, NAME VARCHAR)"
call ok "INSERT INTO Z VALUES (1, 3, 2.5, 'a-b'), (2, 10, 20, 'c'), (3, 0, 7, NULL), (4, -5, 1, 'x*y')"
call is "SELECT ID FROM Z WHERE QTY * PRICE > 100", 2, "a product (it said: Unsupported predicate operator: *)"; call is "SELECT ID FROM Z WHERE QTY + 1 = 4", 1, "a sum"; call is "SELECT ID FROM Z WHERE ID = QTY - 8", 2, "a difference on the right"
call rows "SELECT ID FROM Z WHERE QTY*PRICE>7", 2, "without blanks"; call rows "SELECT ID FROM Z WHERE (QTY + 1) * 2 > 7 AND ID < 3", 2, "parentheses around a value at the start"; call is "SELECT ID FROM Z WHERE 2 * (QTY + 1) = 8", 1, "and in the middle"
call is "SELECT ID FROM Z WHERE QTY + 2 * 3 = 9", 1, "* before +"; call is "SELECT ID FROM Z WHERE PRICE / 2 = 10", 2, "a quotient"; call is "SELECT ID FROM Z WHERE QTY - -5 = 0", 4, "minus a negative number"
call is "SELECT ID FROM Z WHERE QTY = -5", 4, "a negative number is still a number"; call rows "SELECT ID FROM Z WHERE QTY > -1 AND QTY < 4", 2, "and after >"; call is "SELECT ID FROM Z WHERE -QTY = 5", 4, "a minus before a column"
call rows "SELECT ID FROM Z WHERE NAME = 'a-b' OR NAME = 'x*y'", 2, "the signs inside a quoted text are text"; call rows "SELECT ID FROM Z WHERE (ID = 1 OR ID = 2) AND (QTY > 5)", 1, "parentheses around predicates, as before"
call rows "SELECT ID FROM Z WHERE NOT (QTY * 2 > 5)", 2, "under NOT"; call is "SELECT ID FROM Z WHERE PRICE BETWEEN QTY - 1 AND QTY + 1", 1, "in BETWEEN"; call rows "SELECT ID FROM Z WHERE ID IN (1 + 1, 2 * 2)", 2, "in an IN list"
call is "SELECT ID FROM Z WHERE LENGTH(NAME) + ID = 4", 1, "with a function"; call is "SELECT ID FROM Z WHERE NAME || '!' = 'c!'", 2, "|| still joins"; call is "SELECT ID FROM Z WHERE QTY + 1 > 0 AND NAME IS NULL", 3, "beside IS NULL"
call rows "SELECT ID FROM Z WHERE LENGTH(NAME) + 1 > 0", 3, "a sum with NULL is NULL: that row is not found"
call no "SELECT ID FROM Z WHERE QTY + NAME > 1", "SQLPARSEERROR", "a sum with a text that is no number is refused"; call no "SELECT ID FROM Z WHERE 10 / QTY > 1", "SQLPARSEERROR", "a division by zero is refused"
call is "SELECT ID FROM Z WHERE PRICE = 2.5E0", 1, "a number with an exponent"; call is "SELECT ID FROM Z WHERE QTY = +3", 1, "a plus before a number"; call is "SELECT ID FROM Z WHERE PRICE = 25E-1 OR PRICE = 0.0025E+3", 1, "exponents with signs"; call rows "SELECT A.ID FROM Z A JOIN Z B ON A.ID = B.ID WHERE A.QTY + B.QTY > 5", 2, "over a join"
call is "SELECT COUNT(*) FROM Z WHERE PRICE * 1 >= 0", 4, "with COUNT"; call ok "UPDATE Z SET PRICE = 0 WHERE QTY * 2 = 20"; call is "SELECT PRICE FROM Z WHERE ID = 2", 0, "in the WHERE of UPDATE"; call ok "DELETE FROM Z WHERE ID + 0 = 4"; call is "SELECT COUNT(*) FROM Z", 3, "in the WHERE of DELETE"
r = db~execute("SELECT QTY, COUNT(*) AS C FROM Z GROUP BY QTY HAVING COUNT(*) > 0"); call check r~status == .Error~SUCCESS & r~rows~items = 3, "COUNT(*) in HAVING is no product"
say "== text columns without regard to case"
d2 = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work), "ANN", "S", "S"); d2~caselessTexts = .true; plain = db; db = d2
call ok "CREATE TABLE P (ID INTEGER NOT NULL, NAME VARCHAR(20), CODE CHAR(3), PRIMARY KEY (ID))"; call ok "CREATE TABLE Q (ID INTEGER NOT NULL, WHO VARCHAR(20), PRIMARY KEY (ID))"
call ok "INSERT INTO P VALUES (1, 'Ann', 'ab'), (2, 'BOB', 'CD'), (3, 'cy', 'ef')"; call ok "INSERT INTO Q VALUES (1, 'ANN'), (2, 'bob '), (3, 'Zed')"
call is "SELECT ID FROM P WHERE NAME = 'ann'", 1, "ann finds Ann"; call is "SELECT ID FROM P WHERE 'bob' = NAME", 2, "the text on the left"; call rows "SELECT ID FROM P WHERE NAME <> 'ANN'", 2, "<>"; call is "SELECT ID FROM P WHERE NAME LIKE 'a%'", 1, "LIKE"
call rows "SELECT ID FROM P WHERE NAME IN ('ANN', 'CY')", 2, "IN"; call is "SELECT ID FROM P WHERE CODE = 'AB'", 1, "a CHAR column"; call is "SELECT NAME FROM P WHERE ID = 1", "Ann", "the text itself is kept as it was written"
call rows "SELECT P.ID, Q.ID FROM P JOIN Q ON P.NAME = Q.WHO", 2, "a join: Ann and ANN, BOB and bob with a blank"; call is "SELECT P.ID FROM P LEFT JOIN Q ON P.NAME = Q.WHO WHERE Q.ID IS NULL", 3, "LEFT JOIN"
call is "SELECT ID FROM P WHERE NAME || 'x' = 'annx'", 1, "an expression with such a column"; call is "SELECT ID FROM P WHERE UPPER(NAME) = 'ann'", 1, "a function of such a column"
call is "SELECT ID FROM P WHERE NAME > 'ANN' AND NAME < 'c'", 2, "< and >"; call ok "UPDATE P SET CODE = 'zz' WHERE NAME = 'bob'"; call is "SELECT CODE FROM P WHERE ID = 2", "zz ", "in the WHERE of UPDATE"
db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work), "EVE", "S", "S"); call is "SELECT ID FROM P WHERE NAME = 'ann'", 1, "the table says how it compares: a session without the switch reads it the same way"
call ok "CREATE TABLE R (ID INTEGER NOT NULL, NAME VARCHAR(20), PRIMARY KEY (ID))"; call ok "INSERT INTO R VALUES (1, 'Ann')"; call rows "SELECT ID FROM R WHERE NAME = 'ann'", 0, "a table made without the switch compares by the characters, as before"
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
