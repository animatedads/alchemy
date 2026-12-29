/* Exact-value test: DB2 personality over SQLite, restart + transaction */
parse arg mode dbpath
fails = 0
if mode = "create" then engine = .SQLiteWritableDatabaseEngine~create(dbpath)
else engine = .SQLiteWritableDatabaseEngine~new(dbpath)
db2 = .NoSQLServerDB2Personality~new(engine, "MUSE", "ALCH", "ALCH")
if mode = "create" then do
  call ok "CREATE TABLE SHOP (ID INTEGER NOT NULL, NAME VARCHAR(20), QTY INTEGER, PRIMARY KEY (ID))"
  call ok "INSERT INTO SHOP VALUES (1,'APPLES',10)"
  call ok "INSERT INTO SHOP VALUES (2,'PEARS',7)"
  call ok "INSERT INTO SHOP VALUES (3,'PLUMS',7)"
  r = db2~execute("SELECT ID, NAME, QTY FROM SHOP WHERE QTY = 7 ORDER BY ID")
  call check rowsText(r) = "2|PEARS|7;3|PLUMS|7", "select where exact:" rowsText(r)
  call ok "UPDATE SHOP SET QTY = 8 WHERE ID = 2"
  call ok "DELETE FROM SHOP WHERE ID = 1"
  t = db2~transaction
  r = t~execute("INSERT INTO SHOP VALUES (4,'FIGS',3)")
  call check r~message = "QUEUED", "transaction queued"
  r = t~commit
  call check r~status = "COMMITTED", "transaction commit:" r~status
  t = db2~transaction
  r = t~execute("INSERT INTO SHOP VALUES (5,'DATES',1)")
  r = t~rollback
  r = db2~execute("SELECT ID FROM SHOP WHERE ID = 5")
  call check r~rows~items = 0, "rollback discarded"
  r = db2~execute("SELECT * FROM NOSUCH")
  call check r~error = "NOTFOUND", "unknown table NOTFOUND:" r~error
end
r = db2~execute("SELECT ID, NAME, QTY FROM SHOP ORDER BY ID")
call check rowsText(r) = "2|PEARS|8;3|PLUMS|7;4|FIGS|3", "final exact ("mode"):" rowsText(r)
r = db2~execute("SELECT TABNAME FROM SYSCAT.TABLES")
say "SYSCAT.TABLES status="r~status "rows="r~rows~items
if fails = 0 then say "ALL PASS" mode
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
rowsText: procedure
  use arg r
  out = ""
  do row over r~rows
    if out \= "" then out = out";"
    out = out || row["ID"]"|"row["NAME"]"|"row["QTY"]
  end
  return out
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
