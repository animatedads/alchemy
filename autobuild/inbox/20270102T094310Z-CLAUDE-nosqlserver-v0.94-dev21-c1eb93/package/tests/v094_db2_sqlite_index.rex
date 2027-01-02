/* v094_db2_sqlite_index.rex - CREATE INDEX and DROP INDEX through the Db2 personality, on both engines.      */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 Dec 2026.  usage: rexx ... <file | sqlite> <folder>    */
parse arg kind work
if kind == "sqlite" then e = .SQLiteWritableDatabaseEngine~create(work"/i.sqlite")
else e = .FileDatabaseEngine~new(work)
s = .NoSQLServerDB2Personality~new(e, "TOM")
fails = 0
call run "CREATE TABLE EMP (ID INTEGER NOT NULL, NAME VARCHAR(20), PRIMARY KEY (ID))", "SUCCESS"
call run "INSERT INTO EMP VALUES (1,'ANN'),(2,'BOB')", "SUCCESS"
call run "CREATE INDEX IX1 ON EMP (NAME)", "SUCCESS"
call run "CREATE INDEX IX1 ON EMP (ID)", "ERROR"
call run "CREATE INDEX IX2 ON EMP (NOSUCH)", "ERROR"
call run "CREATE INDEX IX3 ON NOSUCH (ID)", "ERROR"
call run "INSERT INTO EMP VALUES (3,'CAT')", "SUCCESS"
call rows "SELECT INDNAME FROM SYSCAT.INDEXES WHERE INDNAME = 'IX1'", 1
call rows "SELECT TABNAME FROM SYSCAT.TABLES", 1
call rows "SELECT COLNAME FROM SYSCAT.COLUMNS WHERE TABNAME = 'EMP'", 2
call rows "SELECT COLNAME FROM SYSCAT.INDEXCOLUSE WHERE INDNAME = 'IX1'", 1
call rows "SELECT ID FROM EMP WHERE NAME = 'CAT'", 1
call native "IX1", 1
if kind == "sqlite" then do      /* another engine on the same file: it still opens, reads and writes */
  s = .NoSQLServerDB2Personality~new(.SQLiteWritableDatabaseEngine~new(work"/i.sqlite"), "TOM")
  call run "UPDATE EMP SET NAME = 'DOG' WHERE ID = 2", "SUCCESS"
  call rows "SELECT ID FROM EMP WHERE NAME = 'DOG'", 1
end
call run "DROP INDEX IX1", "SUCCESS"
call run "DROP INDEX IX1", "ERROR"
call native "IX1", 0
call rows "SELECT INDNAME FROM SYSCAT.INDEXES WHERE INDNAME = 'IX1'", 0
call run "CREATE INDEX IX1 ON EMP (NAME)", "SUCCESS"
call run "DROP TABLE EMP", "SUCCESS"
call native "IX1", 0
call run "CREATE TABLE EMP (ID INTEGER NOT NULL, NAME VARCHAR(20), PRIMARY KEY (ID))", "SUCCESS"
call run "CREATE INDEX IX1 ON EMP (NAME)", "SUCCESS"
if fails = 0 then say "NOSQLSERVER V0.94 DB2 INDEX" kind": OK"
exit fails > 0
run:
  parse arg q, want
  r = s~execute(q)
  got = "ERROR"
  if r~status = "SUCCESS" then got = "SUCCESS"
  if got == want then return
  call wrong q "gave" r~status r~message
  return
rows:
  parse arg q, want
  r = s~execute(q)
  if r~status = "SUCCESS" then if r~rows~items = want then return
  call wrong q "gave" r~status r~message r~rows~items "rows and should give" want
  return
native:      /* what SQLite itself has in the file */
  parse arg name, want
  if kind \== "sqlite" then return
  f = .Stream~new(work"/i.sqlite")
  has = f~charIn(1, f~chars)~pos('CREATE INDEX "'name'" ON "EMP" ("NAME")') > 0
  f~close
  if want = 1 & \has then call wrong "SQLite does not have the index" name
  return
wrong:
  parse arg text
  fails += 1
  say "FAIL" kind":" text
  return
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
