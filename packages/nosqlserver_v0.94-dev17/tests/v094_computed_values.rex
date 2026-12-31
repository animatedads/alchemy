/* v094_computed_values.rex - a value that is computed is computed, in INSERT and in UPDATE (dev14).
   Before, only arithmetic and a subquery were computed; of a text put together with ||, a function, another column
   and a special register the words were kept as the value, with no error (REQ-00017061, found by the AS/400 platform).
   Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 30 Dec 2026.
   usage: rexx v094_computed_values.rex <folder> [<sqlite file>]                                                      */
parse arg work sqlite
fails = 0; checks = 0
engines = .array~of(.array~of("file", .FileDatabaseEngine~new(work)))
if sqlite \= "" then engines~append(.array~of("sqlite", .SQLiteWritableDatabaseEngine~create(sqlite)))
do pair over engines
  kind = pair[1]; db = .NoSQLServerDB2Personality~new(pair[2], "ANN", "SHOP", "SHOP")
  say "==" kind
  /* with a primary key */
  call ok "CREATE TABLE P (NAME VARCHAR(20), WIDE VARCHAR(30), N INTEGER NOT NULL, PRIMARY KEY (N))"
  call ok "INSERT INTO P VALUES('AB', 'Y', 4)"
  call ok "UPDATE P SET WIDE = WIDE || 'ES' WHERE N = 4"; call is "SELECT WIDE FROM P WHERE N = 4", "YES", "texts joined"
  call ok "UPDATE P SET NAME = WIDE WHERE N = 4"; call is "SELECT NAME FROM P WHERE N = 4", "YES", "another column"
  call ok "UPDATE P SET NAME = UPPER('abc') WHERE N = 4"; call is "SELECT NAME FROM P WHERE N = 4", "ABC", "a function"
  call ok "UPDATE P SET NAME = 'WIDE', WIDE = LOWER(WIDE) WHERE N = 4"; call is "SELECT NAME FROM P WHERE N = 4", "WIDE", "a quoted name of a column is a text"; call is "SELECT WIDE FROM P WHERE N = 4", "yes", "beside a computed one"
  call ok "INSERT INTO P VALUES(UPPER('abc'), 'A' || 'B', 5)"; call is "SELECT NAME FROM P WHERE N = 5", "ABC", "INSERT: a function"; call is "SELECT WIDE FROM P WHERE N = 5", "AB", "INSERT: texts joined"
  call ok "INSERT INTO P VALUES(CURRENT_USER, USER, 6)"; call is "SELECT NAME FROM P WHERE N = 6", "ANN", "INSERT: CURRENT_USER"; call is "SELECT WIDE FROM P WHERE N = 6", "ANN", "INSERT: USER"
  call ok "INSERT INTO P VALUES('USER', 'CURRENT DATE', 7)"; call is "SELECT NAME FROM P WHERE N = 7", "USER", "a quoted register is a text"; call is "SELECT WIDE FROM P WHERE N = 7", "CURRENT DATE", "also of two words"
  call ok "INSERT INTO P VALUES(CURRENT USER, CURRENT DATE, 8)"; call is "SELECT NAME FROM P WHERE N = 8", "ANN", "CURRENT USER"; r = db~execute("SELECT WIDE FROM P WHERE N = 8"); call check val(r)~length = 10 & val(r)~pos("-") = 5, "CURRENT DATE is a date:" val(r)
  call ok "UPDATE P SET NAME = USER WHERE N = 7"; call is "SELECT NAME FROM P WHERE N = 7", "ANN", "UPDATE: USER"
  call ok "INSERT INTO P VALUES('it''s', CONCAT(TRIM('  a '), 'b'), 9)"; call is "SELECT NAME FROM P WHERE N = 9", "it's", "a quote in a text"; call is "SELECT WIDE FROM P WHERE N = 9", "ab", "CONCAT and TRIM"
  call ok "INSERT INTO P VALUES(LEFT('abcdef', 2) || RIGHT('abcdef', 2), RTRIM('x  ') || LTRIM('  y'), 10)"; call is "SELECT NAME FROM P WHERE N = 10", "abef", "LEFT and RIGHT"; call is "SELECT WIDE FROM P WHERE N = 10", "xy", "RTRIM and LTRIM"
  call ok "INSERT INTO P VALUES('a' || NULL, 'k', 11)"; call is "SELECT NAME FROM P WHERE N = 11", .nil, "joined with NULL is NULL"
  call no "INSERT INTO P VALUES(NOPE('x'), 'b', 12)", "SQLUNSUPPORTED", "an unknown function is refused, not kept"; call is "SELECT COUNT(*) FROM P WHERE N = 12", 0, "and nothing is there"
  call no "UPDATE P SET NAME = NOPE(WIDE) WHERE N = 4", "SQLUNSUPPORTED", "in UPDATE too"; call is "SELECT NAME FROM P WHERE N = 4", "WIDE", "and nothing is changed"
  call no "INSERT INTO P VALUES(NAME || 'x', 'b', 13)", "SQLUNSUPPORTED", "INSERT knows no column"
  call ok "INSERT INTO P VALUES('plain', 'two  blanks', 14)"; call is "SELECT WIDE FROM P WHERE N = 14", "two  blanks", "a written text is as before"
  call ok "UPDATE P SET N = N + 100 WHERE N = 14"; call is "SELECT NAME FROM P WHERE N = 114", "plain", "arithmetic as before"
  /* without a primary key */
  call ok "CREATE TABLE Q (A VARCHAR(10), B INTEGER)"
  if kind == "sqlite" then do                 /* the writable SQLite engine changes only tables with a primary key: it says so, as before */
    call ok "INSERT INTO Q VALUES('x', 1)"; call no "UPDATE Q SET A = A || 'y'", "SQLUNSUPPORTED", "sqlite without a key: refused, as every UPDATE there"; call is "SELECT COUNT(*) FROM Q WHERE A = 'x'", 1, "and nothing is changed"
    iterate
  end
  call ok "INSERT INTO Q VALUES('x', 1), ('xy', 2), ('x', 3), ('x', 1), (NULL, 9)"
  r = db~execute("UPDATE Q SET A = A || 'y'"); call check r~status == .Error~SUCCESS & r~affectedRows = 5, "no key: all five rows," r~affectedRows
  call is "SELECT COUNT(*) FROM Q WHERE A = 'xy'", 3, "x became xy, three times"; call is "SELECT COUNT(*) FROM Q WHERE A = 'xyy'", 1, "xy became xyy once, not twice"; call is "SELECT COUNT(*) FROM Q WHERE A IS NULL", 1, "NULL stays NULL"
  r = db~execute("UPDATE Q SET B = B + 1 WHERE A = 'xy'"); call check r~status == .Error~SUCCESS & r~affectedRows = 3, "no key: arithmetic," r~affectedRows; call is "SELECT COUNT(*) FROM Q WHERE B = 2", 3, "1 became 2 twice, and 2 stayed"; call is "SELECT COUNT(*) FROM Q WHERE B = 4", 1, "3 became 4"
  call ok "UPDATE Q SET A = UPPER(A), B = B * 2 WHERE B = 9"; call is "SELECT COUNT(*) FROM Q WHERE B = 18 AND A IS NULL", 1, "a row with NULL is found"
  /* dev15: the file engine changes all rows in one pass, so rows may take each other's content */
  call ok "CREATE TABLE R (A VARCHAR(5), B VARCHAR(5))"; call ok "INSERT INTO R VALUES('1','2'),('3','1')"
  call ok "UPDATE R SET A = B, B = A"; call is "SELECT COUNT(*) FROM R WHERE A = '2' AND B = '1'", 1, "A and B change places"; call is "SELECT COUNT(*) FROM R WHERE A = '1' AND B = '3'", 1, "in every row"
  call ok "UPDATE R SET A = A || '0'"; call is "SELECT COUNT(*) FROM R WHERE A = '20' AND B = '1'", 1, "2 became 20"; call is "SELECT COUNT(*) FROM R WHERE A = '10' AND B = '3'", 1, "1 became 10"
  call ok "CREATE TABLE K (N INTEGER NOT NULL, T VARCHAR(5), PRIMARY KEY (N))"; call ok "INSERT INTO K VALUES(1, 'a'), (2, 'b'), (3, 'c')"
  call ok "UPDATE K SET N = N + 1"; call is "SELECT T FROM K WHERE N = 2", "a", "a key moves over the next one: 1 is 2"; call is "SELECT T FROM K WHERE N = 4", "c", "and 3 is 4"; call is "SELECT COUNT(*) FROM K", 3, "three rows still"
  call no "UPDATE K SET N = 9", "CONSTRAINT", "three rows with one key: refused"; call is "SELECT COUNT(*) FROM K WHERE N = 9", 0, "and nothing is changed"
  call no "UPDATE K SET T = NOPE(T) WHERE N > 2", "SQLUNSUPPORTED", "a failure in a row stops all"; call is "SELECT T FROM K WHERE N = 3", "b", "nothing is changed"
  call ok "CREATE TABLE S (A VARCHAR(5))"; call ok "INSERT INTO S VALUES('1'), ('1.0'), ('01')"; call ok "UPDATE S SET A = A || 'x'"
  call is "SELECT COUNT(*) FROM S WHERE A = '1x'", 1, "'1' is not '1.0'"; call is "SELECT COUNT(*) FROM S WHERE A = '1.0x'", 1, "each row its own"; call is "SELECT COUNT(*) FROM S WHERE A = '01x'", 1, "also '01'"
end
say checks "checks," fails "failed"
exit fails > 0
ok: checks += 1; r = db~execute(arg(1)); if r~status == .Error~SUCCESS then return; fails += 1; say "FAIL" kind":" arg(1) "->" r~error":" r~message; return
no: checks += 1; r = db~execute(arg(1)); if r~status \== .Error~SUCCESS then if r~error~string == arg(2) then return; fails += 1; say "FAIL" kind":" arg(3)":" arg(1) "->" r~status r~error r~message; return
is: checks += 1; r = db~execute(arg(1)); v = val(r); if arg(2) == .nil then good = v == .nil; else if v == .nil then good = .false; else good = v~string == arg(2)~string
  if good then return; fails += 1; if v == .nil then v = "<null>"; say "FAIL" kind":" arg(3)":" arg(1) "->" v "(wanted" arg(2)")"; if r~status \== .Error~SUCCESS then say "     " r~error r~message; return
check: checks += 1; if arg(1) then return; fails += 1; say "FAIL" kind":" arg(2); return
val: procedure
  use arg r
  if r~status \== .Error~SUCCESS then return .nil; if r~rows~items = 0 then return .nil
  row = r~rows[1]; vs = row~values; do k over vs; return vs[k]; end; return .nil
::requires "NoSQLServer.cls"
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
