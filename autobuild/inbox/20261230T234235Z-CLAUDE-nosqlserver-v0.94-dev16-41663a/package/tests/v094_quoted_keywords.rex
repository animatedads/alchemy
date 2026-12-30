/* Regression (dev7): quoted text is data, not SQL keywords.
   FETCH FIRST / OPTIMIZE FOR / IN ( inside literals must not be
   searched; IN value lists implemented. */
parse arg dbpath
if dbpath = "" then dbpath = "/tmp/v094_quoted_keywords.sqlite"
fails = 0
engine = .SQLiteWritableDatabaseEngine~create(dbpath)
db2 = .NoSQLServerDB2Personality~new(engine, "MUSE", "ALCH", "ALCH")
call ok "CREATE TABLE T (ID INTEGER NOT NULL, V VARCHAR(80), PRIMARY KEY (ID))"
call ok "INSERT INTO T VALUES (1, 'x FETCH FIRST 5 ROWS ONLY')"
call ok "INSERT INTO T VALUES (2, 'x OPTIMIZE FOR 2 ROWS now')"
call ok "INSERT INTO T VALUES (3, 'x IN (1)')"
call ok "INSERT INTO T VALUES (4, 'plain')"
r = db2~execute("SELECT V FROM T WHERE ID = 1")
call check val(r) == "x FETCH FIRST 5 ROWS ONLY", "fetch-first literal stored:" val(r)
r = db2~execute("SELECT V FROM T WHERE ID = 2")
call check val(r) == "x OPTIMIZE FOR 2 ROWS now", "optimize literal stored:" val(r)
r = db2~execute("SELECT ID FROM T WHERE V = 'x IN (1)' AND ID = 3")
call check r~rows~items = 1, "quoted IN compound search"
r = db2~execute("SELECT ID FROM T WHERE V = 'x FETCH FIRST 5 ROWS ONLY'")
call check r~rows~items = 1, "quoted fetch search"
r = db2~execute("SELECT ID FROM T FETCH FIRST 2 ROWS ONLY")
call check r~rows~items = 2, "real FETCH FIRST still limits:" r~rows~items
r = db2~execute("SELECT ID FROM T OPTIMIZE FOR 2 ROWS")
call check r~rows~items = 4, "real OPTIMIZE FOR stripped:" r~rows~items
r = db2~execute("SELECT ID FROM T WHERE ID IN (1, 3, 99)")
call check r~rows~items = 2, "IN numeric list:" r~rows~items
r = db2~execute("SELECT ID FROM T WHERE V IN ('plain', 'x IN (1)')")
call check r~rows~items = 2, "IN string list:" r~rows~items
r = db2~execute("SELECT ID FROM T WHERE ID NOT IN (1, 2)")
call check r~rows~items = 2, "NOT IN list:" r~rows~items
r = db2~execute("SELECT ID FROM T WHERE ID IN (2) AND V = 'x OPTIMIZE FOR 2 ROWS now'")
call check r~rows~items = 1, "IN list compound with quoted keyword"
if fails = 0 then say "ALL PASS quoted-keywords"
else say "FAILURES" fails
exit fails
ok: procedure expose db2 fails
  parse arg sql
  r = db2~execute(sql)
  if r~status \= "SUCCESS" then do; fails += 1; say "FAIL" sql r~status r~error r~message; end
  return
check: procedure expose fails
  parse arg cond, label
  if cond then say "PASS" label
  else do; fails += 1; say "FAIL" label; end
  return
val: procedure
  use arg r
  if r~rows~items = 0 then return "<no rows>"
  return r~rows[1]["V"]
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
