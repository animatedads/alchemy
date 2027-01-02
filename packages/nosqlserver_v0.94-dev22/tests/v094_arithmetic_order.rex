/* v094_arithmetic_order.rex - dev20: an expression gives the same in a SELECT list, in UPDATE ... SET and in WHERE: * and / before + and -,
   from the left to the right, parentheses first.  Until dev19 SELECT and SET gave 8 for 2 * C + 1 with C = 3, and UPDATE stored it.
   Architecture: Tom Dyer ("Yes", 1 January 2027, 15:48).  Code: Claude (Opus 5.6).
   usage: rexx v094_arithmetic_order.rex <folder>                                                                                    */
parse arg work
.local~fails = 0; .local~checks = 0
call SysMkDir work"/a"; call SysMkDir work"/b"
.local~kind = "db2"; .local~db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work"/a"), "ANN", "S", "S"); call all
.local~kind = "plain"; .local~db = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work"/b")); call all
say "== kept: read from the disk by a new session"
.local~db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(work"/a"), "ANN", "S", "S"); call is "SELECT R AS X FROM P WHERE ID = 1", 7, "what UPDATE stored"
say "== chance expressions, against the same order in ooRexx"
seed = random(1, 1, 4711); ops = "+-*"
do i = 1 to 150
  e = ""; n = random(2, 6); open = 0
  do k = 1 to n
    if k > 1 then e = e ops~substr(random(1, 3), 1); if random(1, 5) = 1 & k < n then do; e = e "("; open += 1; end
    if random(1, 2) = 1 then e = e "C"; else e = e random(1, 9); if open > 0 & random(1, 2) = 1 then do; e = e ")"; open -= 1; end
  end
  e = (e copies(")", open))~space; C = 3; interpret "want =" e; call three e, want
end
say .checks "checks," .fails "failed"; exit .fails > 0
all:
say "== every line in SELECT, in SET and in WHERE:" .kind
call ok "CREATE TABLE P (ID INTEGER NOT NULL PRIMARY KEY, C INTEGER, D DECIMAL(9,2), N INTEGER, R DECIMAL(15,4), V VARCHAR(40))"; call ok "INSERT INTO P VALUES (1, 3, 2.50, NULL, 0, 'a-b')"
do x over .array~of("2 * C + 1|7", "10 - C - 1|6", "10 - C + 1|8", "C + 2 * C|9", "(2 * C) + 1|7", "10 - 3 - 1|6", "24 / 4 / 2|3", "24 / 4 * 2|12", "2 * 12 / 4|6", "-C + 10|7", "- C|-3", "2 * -C|-6", "-C * 2 + 1|-5", "10 - -C|13", "10 - -3|13", "C - 1 - D * 2 + 4|1", "2 * (C + 1) * 3|24", "((C + 1)) * (C - 1)|8", "C*C-1|8", "C-1-1|1", "D * 2 + 1.5|6.5", "D + D * D|8.75", "100 - D * 2 - 1|94", "1E-1 * 10 + 1|2", "2E+1 - 1|19", "+C + 1|4", "(C)|3", "((C))|3", "C - (2 - 1)|2", "20 / (C + 2) - 1|3", "LENGTH(V) * 2 - 1 - 1|4")
  parse var x e "|" want; call three e, want
end
do e over .array~of("1 + N", "N * 2 - 1", "10 - C - N"); call is "SELECT" e "AS X FROM P WHERE ID = 1", .nil, "with NULL"; call ok "UPDATE P SET R =" e; call is "SELECT R AS X FROM P WHERE ID = 1", .nil, "with NULL, stored"; call none "SELECT ID FROM P WHERE" e "> 0 OR" e "<= 0", "with NULL, in WHERE"; end
say "== functions, CASE, aggregates, HAVING, INSERT, joins:" .kind
do x over .array~of("SUM(2 * C + 1)|7", "SUM(C) * 2 + 1|7", "AVG(C - 1 - 1)|1", "COALESCE(N, 2 * C + 1)|7", "COALESCE(N, 1) + 2 * C|7", "CASE WHEN 2 * C + 1 = 7 THEN 10 - C - 1 ELSE 0 END|6", "1 + CASE WHEN C - 1 - 1 = 1 THEN 2 * 3 + 1 ELSE 0 END|8", "CASE WHEN C = 3 THEN 5 ELSE 0 END * 2 + 1|11", "SUBSTR('abcdef', 10 - C - 4, 1)|c"); parse var x e "|" want; call is "SELECT" e "AS X FROM P", want, "a value"; end
call is "SELECT V || '+' || 'c*d' AS X FROM P", "a-b+c*d", "signs in a quoted text are text"; call is "SELECT 'n' || C - 1 - 1 AS X FROM P", "n1", "behind ||"
call is "SELECT SUM(C) AS X FROM P HAVING SUM(C) * 2 + 1 = 7", 3, "HAVING gave no row and no error"; call is "SELECT ID AS X FROM P GROUP BY ID HAVING 7 = SUM(C) * 2 + 1 AND 10 - SUM(C) - 1 > 5", 1, "on both sides"; call none "SELECT SUM(C) AS X FROM P HAVING SUM(C) * 2 + 1 = 8", "and when it is not so"; call is "SELECT ID AS X FROM P GROUP BY ID HAVING ID + 1 = 2", 1, "a column of GROUP BY in the arithmetic of HAVING (dev21; refused in dev20)"; call no "SELECT ID AS X FROM P GROUP BY ID HAVING C + 1 = 4", "one that is not in GROUP BY"
call ok "CREATE TABLE T (ID INTEGER NOT NULL PRIMARY KEY, W DECIMAL(9,2))"; call ok "INSERT INTO T VALUES (1, 10 - 3 - 1), (2, 2 * 3 + 1), (3, -5)"; call is "SELECT W AS X FROM T WHERE ID = 1", 6, "INSERT VALUES"; call is "SELECT W AS X FROM T WHERE ID = 2", 7, "INSERT VALUES"; call is "SELECT W AS X FROM T WHERE ID = 3", -5, "a negative number"
call ok "INSERT INTO T SELECT 4, 2 * C + 1 FROM P"; call is "SELECT W AS X FROM T WHERE ID = 4", 7, "INSERT SELECT"; call is "SELECT P.C * 2 + T.W - 1 AS X FROM P JOIN T ON T.ID = P.ID", 11, "over a join"; call ok "UPDATE T SET W = (SELECT MAX(ID) FROM P)"; call is "SELECT W AS X FROM T WHERE ID = 1", 1, "a subquery in parentheses is still one"
call no "SELECT C / 0 + 1 AS X FROM P", "division by zero"; call no "UPDATE P SET R = C - V", "a text that is no number"; call ok "UPDATE P SET R = 2 * C + 1"
return
/* one expression in the three places */
three: call is "SELECT" arg(1) "AS X FROM P WHERE ID = 1", arg(2), "SELECT"; call ok "UPDATE P SET R =" arg(1) "WHERE ID = 1"; call is "SELECT R AS X FROM P WHERE ID = 1", arg(2), "stored by SET R =" arg(1); call is "SELECT ID AS X FROM P WHERE" arg(1) "=" arg(2), 1, "WHERE"; return
ok: .local~checks += 1; r = .db~execute(arg(1)); if r~status == .Error~SUCCESS then return; .local~fails += 1; say "FAIL" .kind":" arg(1)~left(160) "->" r~error":" r~message; return
no: .local~checks += 1; r = .db~execute(arg(1)); if r~status \== .Error~SUCCESS then return; .local~fails += 1; say "FAIL" .kind":" arg(2)":" arg(1) "was not refused"; return
none: .local~checks += 1; r = .db~execute(arg(1)); if r~status == .Error~SUCCESS then if r~rows~items = 0 then return; .local~fails += 1; say "FAIL" .kind":" arg(2)":" arg(1) r~message; return
is: procedure
  .local~checks += 1; r = .db~execute(arg(1)); v = "?"; if r~status \== .Error~SUCCESS then v = "!"r~message; else if r~rows~items = 0 then v = "no row"; else do; vs = r~rows[1]~values; do k over vs; v = vs[k]; end; end
  want = arg(2); if want == .nil then good = v == .nil; else if v == .nil then good = .false; else if datatype(v, "N") & datatype(want, "N") then good = v = want; else good = v~string == want
  if good then return; .local~fails += 1; say "FAIL" .kind":" arg(3)":" arg(1) "-> [" || v || "] wanted [" || want || "]"; return
::requires "NoSQLServer.cls"
::requires "NoSQLServerDB2Personality.cls"
