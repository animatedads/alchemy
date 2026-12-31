/* v094_exact_values.rex - four faults found against a real MySQL 8.0.46 (REQ-00016815), repaired in dev18:
   numbers of more than nine digits, a carriage return in a text, the text \N, SQL words inside a quoted text.
   Architecture: Tom Dyer ("Continue", 31 December 2026).  Code: Claude (Fable 5.2).
   usage: rexx v094_exact_values.rex <folder>                                                                       */
parse arg work
fails = 0; checks = 0; kind = "file"
db = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work))
crlf = "0D0A"~x2c; esc = "1B"~x2c; cr = "0D"~x2c
say "== numbers of more than nine digits"
call ok "CREATE TABLE T (ID INTEGER NOT NULL PRIMARY KEY, TOTAL DECIMAL, NAME VARCHAR)"
call ok "INSERT INTO T VALUES(1, 99999999.99, 'a')"; call ok "INSERT INTO T VALUES(2, 100000000000000.01, 'b')"; call ok "INSERT INTO T VALUES(3, 100000000000000.02, 'c')"; call ok "INSERT INTO T VALUES(4, 0.01, 'd')"
call is "SELECT SUM(TOTAL) FROM T WHERE ID = 1", "99999999.99", "SUM of one row is the row (it gave 100000000)"; call is "SELECT SUM(TOTAL) FROM T", "200000100000000.03", "SUM of all"
call is "SELECT ID FROM T WHERE TOTAL = 100000000000000.02", 3, "= tells .01 from .02"; call is "SELECT COUNT(*) FROM T WHERE TOTAL = 100000000000000.02", 1, "and finds one row, not two"; call is "SELECT ID FROM T WHERE TOTAL > 100000000000000.01", 3, ">"
call is "SELECT ID FROM T ORDER BY TOTAL DESC", 3, "ORDER BY"; call is "SELECT MAX(TOTAL) FROM T", "100000000000000.02", "MAX"; call is "SELECT TOTAL + 1 FROM T WHERE ID = 2", "100000000000001.01", "arithmetic"; call is "SELECT TOTAL * 2 FROM T WHERE ID = 1", "199999999.98", "a product"
call is "SELECT ID FROM T WHERE TOTAL BETWEEN 99999999.98 AND 99999999.995", 1, "BETWEEN"; call is "SELECT ID FROM T WHERE TOTAL IN (99999999.99, 5)", 1, "IN"
call ok "UPDATE T SET TOTAL = TOTAL + 0.01 WHERE ID = 2"; call is "SELECT TOTAL FROM T WHERE ID = 2", "100000000000000.02", "a computed UPDATE keeps all digits"
call ok "DELETE FROM T WHERE TOTAL = 100000000000000.02"; call is "SELECT COUNT(*) FROM T", 2, "DELETE by = reaches the two rows that are equal, and no other"
call is "SELECT 1 / 3 FROM T WHERE ID = 1", "0.333333333", "a quotient that does not come out even has nine digits, as before"; call is "SELECT 10 / 4 FROM T WHERE ID = 1", "2.5", "one that does is whole"; call is "SELECT 200000000000 / 3 FROM T WHERE ID = 1", "66666666666.67", "a large one loses no whole unit"
call is "SELECT AVG(TOTAL) FROM T", "50000000", "AVG"; call is "SELECT 12345678901234567890 + 1 FROM T WHERE ID = 1", "12345678901234567891", "twenty digits"
say "== a carriage return, the text \N, an escape character"
call ok "CREATE TABLE X (ID INTEGER NOT NULL PRIMARY KEY, NAME VARCHAR)"
texts = .array~of("line one" || crlf || "line two", "\N", "a" || esc || "r b", esc || "0\N", "tail" || cr, "x" || "0A"~x2c || "y", esc, "\N" || crlf, cr || cr, "plain")
do i = 1 to texts~items; call ok "INSERT INTO X VALUES(" || i || ", '" || texts[i] || "')"; end
call ok "INSERT INTO X VALUES(99, NULL)"
db = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work))                 /* read from the disk, not from a cache */
do i = 1 to texts~items; r = db~execute("SELECT NAME FROM X WHERE ID =" i); v = r~rows[1]~values["NAME"]; if v == .nil then v = "<NULL>"; call check v == texts[i], "text" i "comes back as it went in:" c2x(v) "for" c2x(texts[i]); end
call is "SELECT NAME FROM X WHERE ID = 99", .nil, "NULL is still NULL"; call is "SELECT COUNT(*) FROM X WHERE NAME IS NULL", 1, "and it is the only one"; call is "SELECT ID FROM X WHERE NAME = '\N'", 2, "the text \N is found"
call ok "UPDATE X SET NAME = 'u" || crlf || "v' WHERE ID = 10"; r = db~execute("SELECT NAME FROM X WHERE ID = 10"); call check r~rows[1]~values["NAME"] == "u" || crlf || "v", "UPDATE keeps it too"
call ok "UPDATE X SET NAME = NAME || '!' WHERE ID = 1"; r = db~execute("SELECT NAME FROM X WHERE ID = 1"); call check r~rows[1]~values["NAME"] == texts[1] || "!", "and a computed UPDATE"
s = .stream~new(work || "/tables/X/table.yaml"); t = s~charin(1, s~chars); s~close; call check t~pos("escapes") > 0, "the table says that it escapes"
say "== a table made before dev18 is read and written as before"
s = .stream~new(work || "/tables/X/table.yaml"); t = s~charin(1, s~chars); s~close; p = t~pos("escapes"); e = t~pos("0A"~x2c, p); t = t~left(p - 1) || t~substr(e + 1)~strip("L"); s = .stream~new(work || "/tables/X/table.yaml"); s~open("WRITE REPLACE"); s~charout(t); s~close
db = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work)); r = db~execute("SELECT NAME FROM X WHERE ID = 1"); v = r~rows[1]~values["NAME"]; call check v~pos(esc) > 0, "without the key the escape is not taken back (old tables are not touched):" c2x(v)
say "== SQL words inside a quoted text"
call ok "CREATE TABLE W (ID INTEGER NOT NULL PRIMARY KEY, NAME VARCHAR, N INTEGER)"
words = .array~of("a LEFT JOIN b", "NOT IN (SELECT 1)", "x UNION SELECT y", "a WHERE b ORDER BY c", "GROUP BY x HAVING y", "INNER JOIN t ON a = b", "c FULL JOIN d", "e RIGHT OUTER JOIN f", "g NATURAL JOIN h", "(SELECT MAX(ID) FROM W)", "x JOIN y")
do i = 1 to words~items; call ok "INSERT INTO W VALUES(" || i || ", '" || words[i] || "', 0)"; end
do i = 1 to words~items; call is "SELECT ID FROM W WHERE NAME = '" || words[i] || "'", i, "SELECT ... WHERE NAME = '" || words[i] || "'"; end
call is "SELECT COUNT(*) FROM W WHERE NAME = 'NOT IN (SELECT 1)'", 1, "COUNT"; call ok "UPDATE W SET N = 1 WHERE NAME = 'NOT IN (SELECT 1)'"; call is "SELECT N FROM W WHERE ID = 2", 1, "UPDATE"; call ok "DELETE FROM W WHERE NAME = '(SELECT MAX(ID) FROM W)'"; call is "SELECT COUNT(*) FROM W", words~items - 1, "DELETE"
call is "SELECT COUNT(*) FROM W WHERE NAME = 'a LEFT JOIN b' OR NAME = 'x JOIN y'", 2, "two of them in one WHERE"
call ok "CREATE TABLE V (ID INTEGER NOT NULL PRIMARY KEY, TAG VARCHAR)"; call ok "INSERT INTO V VALUES(1, 'one')"; r = db~execute("SELECT W.ID, V.TAG FROM W JOIN V ON W.ID = V.ID"); call check r~status == .Error~SUCCESS & r~rows~items = 1, "a real JOIN still joins:" r~message
say "== a subquery that stands for one value, in the WHERE of a plain SELECT"
call is "SELECT ID FROM W WHERE ID = (SELECT MAX(ID) FROM V)", 1, "WHERE ID = (SELECT MAX(ID) FROM V) (it said: Unexpected predicate token: SELECT)"; call is "SELECT NAME FROM W WHERE ID = (SELECT MAX(ID) FROM V) AND N = 0", "a LEFT JOIN b", "with AND behind it"
call ok "INSERT INTO V VALUES(2, 'NOT IN (SELECT 1)')"; call is "SELECT ID FROM W WHERE NAME = (SELECT TAG FROM V WHERE ID = 2)", 2, "a text with SQL words comes out of the subquery as a text"
call is "SELECT COUNT(*) FROM W WHERE ID > (SELECT MIN(ID) FROM V) AND ID < (SELECT MAX(ID) FROM W)", words~items - 3, "two of them"; call is "SELECT COUNT(*) FROM W WHERE ID = (SELECT ID FROM V WHERE ID = 77)", 0, "no row is NULL, and nothing is equal to it"
call no "SELECT ID FROM W WHERE ID = (SELECT ID FROM V)", "SQLPARSEERROR", "two rows where one value is wanted"; r = db~execute("SELECT ID FROM W WHERE ID = (SELECT ID, TAG FROM V WHERE ID = 1)"); call check r~status \== .Error~SUCCESS, "two columns where one value is wanted"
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
