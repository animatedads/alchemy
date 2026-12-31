/* Atomicity test: DB2 personality over SQLite, dev3.
   Modes: setup DB | halfway DB | child DB N READYFILE | verify DB N
   halfway: statement 2 of 3 fails -> none applied.
   child: queues N inserts, writes READYFILE, commits (parent kills -9).
   verify: row count is 0 or N, never partial. */
parse arg mode dbpath n ready
fails = 0
select
  when mode = "setup" then do
    engine = .SQLiteWritableDatabaseEngine~create(dbpath)
    db2 = .NoSQLServerDB2Personality~new(engine, "MUSE", "ALCH", "ALCH")
    r = db2~execute("CREATE TABLE SHOP (ID INTEGER NOT NULL, NAME VARCHAR(20), QTY INTEGER, PRIMARY KEY (ID))")
    call check r~status = "SUCCESS", "setup create:" r~status r~message
    r = db2~execute("INSERT INTO SHOP VALUES (1,'APPLES',10)")
    call check r~status = "SUCCESS", "setup insert:" r~status r~message
  end
  when mode = "halfway" then do
    engine = .SQLiteWritableDatabaseEngine~new(dbpath)
    db2 = .NoSQLServerDB2Personality~new(engine, "MUSE", "ALCH", "ALCH")
    t = db2~transaction
    r = t~execute("INSERT INTO SHOP VALUES (2,'PEARS',7)")
    r = t~execute("INSERT INTO SHOP VALUES (1,'DUPLICATE',1)")
    r = t~execute("INSERT INTO SHOP VALUES (3,'PLUMS',7)")
    r = t~commit
    call check r~status \= "COMMITTED", "halfway commit refused:" r~status
    r = db2~execute("SELECT ID FROM SHOP ORDER BY ID")
    call check r~rows~items = 1, "halfway none applied, rows="r~rows~items
    /* normal commit still works after failure */
    t = db2~transaction
    r = t~execute("INSERT INTO SHOP VALUES (2,'PEARS',7)")
    r = t~execute("UPDATE SHOP SET QTY = 11 WHERE ID = 1")
    r = t~commit
    call check r~status = "COMMITTED", "normal commit after failure:" r~status
    r = db2~execute("SELECT ID, QTY FROM SHOP ORDER BY ID")
    call check r~rows~items = 2 & r~rows[1]["QTY"] = 11, "normal commit exact"
    /* rollback still discards */
    t = db2~transaction
    r = t~execute("DELETE FROM SHOP WHERE ID = 2")
    r = t~rollback
    r = db2~execute("SELECT ID FROM SHOP")
    call check r~rows~items = 2, "rollback discarded"
  end
  when mode = "child" then do
    engine = .SQLiteWritableDatabaseEngine~new(dbpath)
    db2 = .NoSQLServerDB2Personality~new(engine, "MUSE", "ALCH", "ALCH")
    t = db2~transaction
    do i = 100 to 100 + n - 1
      r = t~execute("INSERT INTO SHOP VALUES ("i",'ITEM"i"',1)")
    end
    s = .stream~new(ready); s~open("write replace"); s~lineout("READY"); s~close
    r = t~commit
    say "CHILD COMMIT" r~status
  end
  when mode = "verify" then do
    engine = .SQLiteWritableDatabaseEngine~new(dbpath)
    db2 = .NoSQLServerDB2Personality~new(engine, "MUSE", "ALCH", "ALCH")
    r = db2~execute("SELECT ID FROM SHOP WHERE ID >= 100")
    call check r~rows~items = 0 | r~rows~items = n, "kill all-or-none, rows="r~rows~items "of" n
    say "VERIFY ROWS" r~rows~items "OF" n
  end
  otherwise do; say "unknown mode" mode; exit 2; end
end
if fails = 0 then say "ALL PASS" mode
else say "FAILURES" fails mode
exit fails
check: procedure expose fails
  parse arg cond, label
  if cond then say "PASS" label
  else do; fails += 1; say "FAIL" label; end
  return
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
