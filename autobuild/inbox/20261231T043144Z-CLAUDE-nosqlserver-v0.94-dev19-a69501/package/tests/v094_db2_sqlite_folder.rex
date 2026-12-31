/* v094_db2_sqlite_folder.rex - two SQLite databases in one folder keep their Db2 names apart.                */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 Dec 2026.  usage: rexx ... <folder>                    */
parse arg work
fails = 0
one = open("one", .true)
two = open("two", .true)
do s over .array~of(one, two)
  call run s, "CREATE TABLE EMP (ID INTEGER NOT NULL, NAME VARCHAR(20), CONSTRAINT PKE PRIMARY KEY (ID))", "SUCCESS"
  call run s, "CREATE INDEX IX1 ON EMP (NAME)", "SUCCESS"
end
call run two, "CREATE TABLE ONLYTWO (ID INTEGER NOT NULL, CONSTRAINT PK2 PRIMARY KEY (ID))", "SUCCESS"
call run one, "DROP INDEX IX1", "SUCCESS"
call names one, "SELECT INDNAME AS N FROM SYSCAT.INDEXES", "PKE"
call names two, "SELECT INDNAME AS N FROM SYSCAT.INDEXES", "IX1 PK2 PKE"
call names one, "SELECT CONSTNAME AS N FROM SYSCAT.TABCONST", "PKE"
call names two, "SELECT CONSTNAME AS N FROM SYSCAT.TABCONST", "PK2 PKE"
call run one, "DROP TABLE EMP", "SUCCESS"
call names two, "SELECT CONSTNAME AS N FROM SYSCAT.TABCONST", "PK2 PKE"
/* an index made by another program is seen, and can be dropped */
address system 'python3 -c "import sqlite3,sys; c=sqlite3.connect(sys.argv[1]); c.execute(''CREATE UNIQUE INDEX theirs ON EMP (NAME, ID)''); c.commit()"' work"/two.sqlite"
two = open("two", .false)
call names two, "SELECT INDNAME AS N FROM SYSCAT.INDEXES WHERE UNIQUERULE = 'U'", "THEIRS"
call names two, "SELECT COLNAME AS N FROM SYSCAT.INDEXCOLUSE WHERE INDNAME = 'THEIRS'", "ID NAME"
call run two, "CREATE INDEX THEIRS ON EMP (NAME)", "ERROR"
call run two, "DROP INDEX THEIRS", "SUCCESS"
call names two, "SELECT INDNAME AS N FROM SYSCAT.INDEXES WHERE UNIQUERULE = 'U'", ""
/* names written before dev13, in the file that the folder shared, are still found */
call SysMkDir work"/old"
old = .NoSQLServerDB2Personality~new(.SQLiteWritableDatabaseEngine~create(work"/old/a.sqlite"), "TOM")
call run old, "CREATE TABLE EMP (ID INTEGER NOT NULL, CONSTRAINT OLDNAME PRIMARY KEY (ID))", "SUCCESS"
if SysFileMove(work"/old/a.sqlite.db2.yaml", work"/old/db2-personality.yaml") \= 0 then call wrong "no file of its own for the names"
call names old, "SELECT CONSTNAME AS N FROM SYSCAT.TABCONST", "OLDNAME"
if fails = 0 then say "NOSQLSERVER V0.94 DB2 NAMES FOR EACH SQLITE DATABASE: OK"
exit fails > 0
open:
  parse arg name, new
  if new then return .NoSQLServerDB2Personality~new(.SQLiteWritableDatabaseEngine~create(work"/"name".sqlite"), "TOM")
  return .NoSQLServerDB2Personality~new(.SQLiteWritableDatabaseEngine~new(work"/"name".sqlite"), "TOM")
run:
  use arg s, q, want
  r = s~execute(q)
  got = "ERROR"
  if r~status = "SUCCESS" then got = "SUCCESS"
  if got \== want then call wrong q "gave" r~status r~message
  return
names:
  use arg s, q, want
  r = s~execute(q)
  list = .array~new
  do row over r~rows
    list~append(row["N"]~string)
  end
  got = list~sort~makeString("L", " ")
  if r~status \= "SUCCESS" | got \== want then call wrong q "gave" r~status r~message got "and should give" want
  return
wrong:
  parse arg text
  fails += 1
  say "FAIL" text
  return
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
