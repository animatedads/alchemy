/* Exact-value test: in-file change journal (dev5, REQ-00016149).
   Modes: main DB | restart DB | fixture DB(copy of v074 fixture)
   Outside writes go through raw python3 sqlite3 (helper script),
   never through the engine, so trigger capture is what is proved. */
parse arg mode dbpath
fails = 0
helper = .context~package~name
slash = helper~lastPos("/")
if slash > 0 then helper = helper~left(slash) || "v094_change_journal_outside.py"
else helper = "tests/v094_change_journal_outside.py"

select
  when mode = "main" then do
    engine = .SQLiteWritableDatabaseEngine~create(dbpath)
    db2 = .NoSQLServerDB2Personality~new(engine, "MUSE", "ALCH", "ALCH")
    call check engine~generation("SHOP") == .nil, "generation unknown table is nil"
    c = engine~changedSince("SHOP", .nil)
    call check c["status"] = "SCAN" & c["reason"] = "TABLE_NOT_FOUND", "changedSince missing table SCAN:" c["reason"]
    call ok "CREATE TABLE SHOP (ID INTEGER NOT NULL, NAME VARCHAR(20), QTY INTEGER, PRIMARY KEY (ID))"
    call check engine~generation("SHOP") = 0, "generation 0 after create"
    call check engine~tableNames~items = 1 & engine~tableNames[1] = "SHOP", "meta tables hidden from tableNames"
    call check engine~readCatalog["tables"]~items = 1, "meta tables hidden from readCatalog"
    call ok "INSERT INTO SHOP VALUES (1,'APPLES',10)"
    call ok "INSERT INTO SHOP VALUES (2,'PEARS',7)"
    call check engine~generation("SHOP") = 2, "generation advances per row"
    c = engine~changedSince("SHOP", 0)
    call check c["status"] = "OK" & rowidsText(c) = "1,2" & c["generation"] = 2, "changedSince 0 exact:" rowidsText(c)
    call check c["entries"]~items = 2 & c["entries"][1]["op"] = "INSERT" & c["entries"][2]["generation"] = 2, "entries exact"
    c = engine~changedSince("SHOP", 2)
    call check c["status"] = "OK" & c["rowids"]~items = 0, "changedSince current empty OK"
    c = engine~changedSince("SHOP", .nil)
    call check c["status"] = "SCAN" & c["reason"] = "NO_BASELINE", "no baseline SCAN"
    c = engine~changedSince("SHOP", 99)
    call check c["status"] = "SCAN" & c["reason"] = "BASELINE_AHEAD", "baseline ahead SCAN"
    call ok "UPDATE SHOP SET QTY = 8 WHERE ID = 2"
    call check engine~generation("SHOP") = 3, "generation after update"
    c = engine~changedSince("SHOP", 2)
    call check c["status"] = "OK" & rowidsText(c) = "2" & c["entries"][1]["op"] = "UPDATE", "changedSince update exact"
    call ok "DELETE FROM SHOP WHERE ID = 1"
    call check engine~generation("SHOP") = 4, "generation after delete"
    c = engine~changedSince("SHOP", 3)
    call check c["status"] = "OK" & rowidsText(c) = "1" & c["entries"][1]["op"] = "DELETE", "changedSince delete exact"
    /* Outside writer, raw sqlite3: trigger must catch it. */
    call outside "insert9"
    call check engine~generation("SHOP") = 5, "outside insert caught, generation 5"
    c = engine~changedSince("SHOP", 4)
    call check c["status"] = "OK" & rowidsText(c) = "9", "changedSince outside exact"
    /* Outside rollback: rows and journal roll back together. */
    call outside "rollback10"
    call check engine~generation("SHOP") = 5, "outside rollback leaves generation"
    c = engine~changedSince("SHOP", 5)
    call check c["status"] = "OK" & c["rowids"]~items = 0, "outside rollback no journal"
    r = db2~execute("SELECT ID FROM SHOP WHERE ID = 10")
    call check r~rows~items = 0, "outside rollback row absent"
    /* Queued transaction commit journals in the same batch. */
    t = db2~transaction
    r = t~execute("INSERT INTO SHOP VALUES (11,'FIGS',3)")
    r = t~execute("UPDATE SHOP SET QTY = 2 WHERE ID = 9")
    r = t~commit
    call check r~status = "COMMITTED", "queued commit:" r~status
    call check engine~generation("SHOP") = 7, "generation after queued commit"
    c = engine~changedSince("SHOP", 5)
    call check c["status"] = "OK" & rowidsText(c) = "11,9", "changedSince queued exact:" rowidsText(c)
    /* Queued rollback discards rows and journal alike. */
    t = db2~transaction
    r = t~execute("INSERT INTO SHOP VALUES (12,'DATES',1)")
    r = t~rollback
    call check engine~generation("SHOP") = 7, "queued rollback leaves generation"
    r = db2~execute("SELECT ID FROM SHOP WHERE ID = 12")
    call check r~rows~items = 0, "queued rollback row absent"
    /* Queued halfway failure: none applied, state FAILED. */
    t = db2~transaction
    r = t~execute("INSERT INTO SHOP VALUES (13,'HALF',1)")
    r = t~execute("INSERT INTO SHOP VALUES (11,'DUPLICATE',1)")
    r = t~execute("INSERT INTO SHOP VALUES (14,'HALF2',1)")
    r = t~commit
    call check r~status \= "COMMITTED" & t~state = "FAILED", "halfway refused, state FAILED:" t~state
    call check engine~generation("SHOP") = 7, "halfway leaves generation"
    r = db2~execute("SELECT ID FROM SHOP WHERE ID >= 13")
    call check r~rows~items = 0, "halfway none applied"
    /* Prune: older baseline must SCAN, kept baseline stays exact. */
    r = engine~pruneChangeJournal("SHOP", 2)
    call check r~status = "SUCCESS", "prune succeeds:" r~status r~message
    c = engine~changedSince("SHOP", 4)
    call check c["status"] = "SCAN" & c["reason"] = "JOURNAL_TRIMMED" & c["trimmedThrough"] = 5, "pruned baseline SCAN:" c["reason"]
    c = engine~changedSince("SHOP", 5)
    call check c["status"] = "OK" & rowidsText(c) = "11,9", "kept baseline still exact"
    r = engine~pruneChangeJournal("SHOP", 100)
    call check r~status = "SUCCESS" & r~affectedRows = 0, "prune keeping more is no-op"
    r = engine~pruneChangeJournal("SHOP", -1)
    call check r~status \= "SUCCESS", "prune negative refused"
    /* Existing untracked table: newly tracked reports SCAN, then exact. */
    call outside "legacy"
    call check engine~generation("LEGACY") == .nil, "legacy untracked generation nil"
    c = engine~changedSince("LEGACY", .nil)
    call check c["status"] = "SCAN" & c["reason"] = "NEWLY_TRACKED" & c["generation"] = 0, "newly tracked SCAN:" c["reason"]
    call check engine~tableNames~items = 2, "meta still hidden with two tables"
    call ok "INSERT INTO LEGACY VALUES (3,'NEW')"
    call check engine~generation("LEGACY") = 1, "legacy generation after engine insert"
    c = engine~changedSince("LEGACY", 0)
    call check c["status"] = "OK" & rowidsText(c) = "3", "legacy changedSince exact"
    call outside "legacy4"
    call check engine~generation("LEGACY") = 2, "legacy outside insert caught"
    c = engine~changedSince("LEGACY", 1)
    call check c["status"] = "OK" & rowidsText(c) = "4", "legacy outside changedSince exact"
    /* Drop cleans the journal. The generation goes on, so no old baseline fits the new table (dev9). */
    old = engine~generation("LEGACY")
    call ok "DROP TABLE LEGACY"
    call check engine~generation("LEGACY") == .nil, "dropped table generation nil"
    call ok "CREATE TABLE LEGACY (ID INTEGER NOT NULL, NAME VARCHAR(20), PRIMARY KEY (ID))"
    call check engine~generation("LEGACY") = old + 1, "recreated generation goes on:" old engine~generation("LEGACY")
    call ok "INSERT INTO LEGACY VALUES (7,'AGAIN')"
    c = engine~changedSince("LEGACY", old + 1)
    call check c["status"] = "OK" & rowidsText(c) = "7", "recreated changedSince exact, no stale history"
    do b = 0 to old
      c = engine~changedSince("LEGACY", b)
      call check c["status"] = "SCAN" & c["reason"] = "JOURNAL_TRIMMED", "baseline" b "of the dropped table is SCAN"
    end
    /* Reserved names refused. */
    r = db2~execute("CREATE TABLE __NOSQL_EVIL (ID INTEGER)")
    call check r~status \= "SUCCESS", "reserved create refused"
    r = engine~ensureChangeTracking("__nosql_gen")
    call check r~status \= "SUCCESS", "reserved ensure refused"
    r = engine~ensureChangeTracking("SHOP")
    call check r~status = "SUCCESS" & engine~generation("SHOP") = 7, "ensure on tracked table is harmless"
  end
  when mode = "restart" then do
    engine = .SQLiteWritableDatabaseEngine~new(dbpath)
    db2 = .NoSQLServerDB2Personality~new(engine, "MUSE", "ALCH", "ALCH")
    call check engine~generation("SHOP") = 7, "restart generation persists"
    c = engine~changedSince("SHOP", 5)
    call check c["status"] = "OK" & rowidsText(c) = "11,9", "restart changedSince old baseline exact"
    c = engine~changedSince("SHOP", 4)
    call check c["status"] = "SCAN" & c["reason"] = "JOURNAL_TRIMMED", "restart trimmed baseline SCAN"
    call check engine~generation("LEGACY") = 4, "restart legacy generation"
    r = db2~execute("SELECT ID, NAME, QTY FROM SHOP ORDER BY ID")
    call check rowsText(r) = "2|PEARS|8;9|OUTSIDE|2;11|FIGS|3", "restart rows exact:" rowsText(r)
    call check engine~tableNames~items = 2, "restart meta hidden"
  end
  when mode = "fixture" then do
    /* Opening/reading must not modify the file (fixtures). */
    before = readAll(dbpath)
    engine = .SQLiteWritableDatabaseEngine~new(dbpath)
    names = engine~tableNames
    call check names~items >= 1, "fixture tables visible:" names~items
    call check engine~generation(names[1]) == .nil, "fixture table untracked, no install on read"
    c = engine~changedSince("wr", .nil)
    call check c["status"] = "SCAN" & c["reason"] = "WITHOUT_ROWID", "without-rowid SCAN, not installed:" c["reason"]
    r = engine~ensureChangeTracking("wr")
    call check r~status \= "SUCCESS", "without-rowid ensure refused"
    after = readAll(dbpath)
    call check before == after, "fixture bytes unchanged by open/read"
  end
  otherwise do; say "unknown mode" mode; exit 2; end
end
if fails = 0 then say "ALL PASS" mode
else say "FAILURES" fails mode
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
outside: procedure expose helper dbpath fails
  parse arg what
  address system "python3" helper dbpath what
  if rc \= 0 then do; fails += 1; say "FAIL outside writer" what "rc="rc; end
  return
rowidsText: procedure
  use arg c
  out = ""
  do id over c["rowids"]
    if out \= "" then out = out","
    out = out || id
  end
  return out
rowsText: procedure
  use arg r
  out = ""
  do row over r~rows
    if out \= "" then out = out";"
    out = out || row["ID"]"|"row["NAME"]"|"row["QTY"]
  end
  return out
readAll: procedure
  parse arg path
  s = .stream~new(path)
  s~open("read")
  data = s~charin(1, s~chars)
  s~close
  return data
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
