/* Regression (dev6): whitespace inside quoted literals preserved exactly.
   normalize collapsed blanks over the whole statement (text~space),
   so 'a  b' was stored as 'a b' on every personality write. */
parse arg dbpath
if dbpath = "" then dbpath = "/tmp/v094_literal_whitespace.sqlite"
fails = 0
engine = .SQLiteWritableDatabaseEngine~create(dbpath)
db2 = .NoSQLServerDB2Personality~new(engine, "MUSE", "ALCH", "ALCH")
tab = "09"x
call ok "CREATE TABLE NOTES (ID INTEGER NOT NULL, BODY VARCHAR(80), PRIMARY KEY (ID))"
call ok "INSERT INTO NOTES VALUES (1, 'a  b   c')"
call ok "INSERT INTO NOTES VALUES (2, 'x" || tab || tab || "y')"
call ok "INSERT INTO NOTES VALUES (3, 'it''s  fine')"
call ok "INSERT  INTO   NOTES   VALUES (4, '  lead and trail  ')"
r = db2~execute("SELECT BODY FROM NOTES WHERE ID = 1")
call check val(r) == "a  b   c", "double spaces stored:" val(r)
r = db2~execute("SELECT BODY FROM NOTES WHERE ID = 2")
call check val(r) == "x" || tab || tab || "y", "tabs in literal stored"
r = db2~execute("SELECT BODY FROM NOTES WHERE ID = 3")
call check val(r) == "it's  fine", "escaped quote + double space:" val(r)
r = db2~execute("SELECT BODY FROM NOTES WHERE ID = 4")
call check val(r) == "  lead and trail  ", "leading/trailing blanks in literal"
r = db2~execute("SELECT ID FROM NOTES WHERE BODY = 'a  b   c'")
call check r~rows~items = 1, "where literal double space matches"
r = db2~execute("SELECT ID FROM NOTES WHERE BODY = 'a b c'")
call check r~rows~items = 0, "collapsed form does not match"
call ok "UPDATE NOTES SET BODY = 'p  q' WHERE ID = 1"
r = db2~execute("SELECT BODY FROM NOTES WHERE ID = 1")
call check val(r) == "p  q", "update literal preserved"
t = db2~transaction
r = t~execute("INSERT INTO NOTES VALUES (5, 'txn  row')")
r = t~commit
call check r~status = "COMMITTED", "transaction commit:" r~status
r = db2~execute("SELECT BODY FROM NOTES WHERE ID = 5")
call check val(r) == "txn  row", "transaction literal preserved:" val(r)
if fails = 0 then say "ALL PASS literal-whitespace"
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
  return r~rows[1]["BODY"]
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
