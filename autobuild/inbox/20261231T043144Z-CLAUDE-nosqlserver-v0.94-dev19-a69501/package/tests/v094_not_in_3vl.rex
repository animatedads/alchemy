/* Regression (dev8): leading NOT IN and NULL three-valued logic.
   Claude's WHERE referee (seed 1, dev7): NOT x IN (...) returned every
   row and DELETE ... WHERE NOT x IN (...) deleted the whole table,
   because textual expansion rewrote it as (NOT x = a OR NOT x = b).
   IN/NOT IN are now a predicate with 3VL: UNKNOWN never passes WHERE,
   NOT UNKNOWN is UNKNOWN.  SELECT/UPDATE/DELETE/COUNT must agree. */
parse arg dbpath
if dbpath = "" then dbpath = "/tmp/v094_not_in_3vl.sqlite"
fails = 0
engine = .SQLiteWritableDatabaseEngine~create(dbpath)
db2 = .NoSQLServerDB2Personality~new(engine, "MUSE", "ALCH", "ALCH")
call ok "CREATE TABLE T (ID INTEGER NOT NULL, N INTEGER, V VARCHAR(10), PRIMARY KEY (ID))"
call ok "INSERT INTO T VALUES (1, 1, 'a')"
call ok "INSERT INTO T VALUES (2, 2, 'b')"
call ok "INSERT INTO T VALUES (3, 3, 'c')"
call ok "INSERT INTO T VALUES (4, 4, 'd')"
call ok "INSERT INTO T VALUES (5, NULL, 'e')"
call ok "CREATE TABLE PICK (K INTEGER)"
call ok "INSERT INTO PICK VALUES (1)"
call ok "INSERT INTO PICK VALUES (2)"
call ok "CREATE TABLE PICKN (K INTEGER)"
call ok "INSERT INTO PICKN VALUES (1)"
call ok "INSERT INTO PICKN VALUES (NULL)"

/* Leading NOT, NOT IN, and their combination; ID 5 (N NULL) never passes */
call expect "SELECT ID FROM T WHERE NOT N IN (1, 2) ORDER BY ID", "3 4", "leading NOT IN list"
call expect "SELECT ID FROM T WHERE NOT (N IN (1, 2)) ORDER BY ID", "3 4", "NOT (IN list)"
call expect "SELECT ID FROM T WHERE N NOT IN (1, 2) ORDER BY ID", "3 4", "NOT IN list"
call expect "SELECT ID FROM T WHERE NOT N NOT IN (1, 2) ORDER BY ID", "1 2", "NOT x NOT IN list"
call expect "SELECT ID FROM T WHERE NOT (N NOT IN (1, 2)) ORDER BY ID", "1 2", "NOT (NOT IN list)"
call expect "SELECT ID FROM T WHERE (NOT N IN (1, 2) OR ID = 1) AND ID > 1 ORDER BY ID", "3 4", "leading NOT IN compound"
call expect "SELECT ID FROM T WHERE NOT V IN ('a', 'b') ORDER BY ID", "3 4 5", "leading NOT IN strings"
call expect "SELECT ID FROM T WHERE V IN('a') ORDER BY ID", "1", "IN no space before paren"
call expect "SELECT ID FROM T WHERE T.N IN (1, 2) ORDER BY ID", "1 2", "qualified IN list"

/* NULL in the list: the 3VL trap */
call expect "SELECT ID FROM T WHERE N IN (1, NULL) ORDER BY ID", "1", "IN list with NULL"
call expect "SELECT ID FROM T WHERE N NOT IN (1, NULL) ORDER BY ID", "", "NOT IN list with NULL passes nothing"
call expect "SELECT ID FROM T WHERE NOT N IN (1, NULL) ORDER BY ID", "", "leading NOT IN list with NULL"
call expect "SELECT ID FROM T WHERE NOT (N IN (1, NULL)) ORDER BY ID", "", "NOT (IN list with NULL)"
call expect "SELECT ID FROM T WHERE NOT (N NOT IN (1, NULL)) ORDER BY ID", "1", "NOT (NOT IN list with NULL)"
call expect "SELECT ID FROM T WHERE N IN (1, NULL) OR ID = 3 ORDER BY ID", "1 3", "UNKNOWN OR TRUE"
call expect "SELECT ID FROM T WHERE NOT (N IN (1, NULL) OR ID = 3) ORDER BY ID", "", "NOT (UNKNOWN OR ...)"
call expect "SELECT ID FROM T WHERE N NOT IN (1, 2) OR ID = 1 ORDER BY ID", "1 3 4", "NOT IN OR TRUE"

/* Subquery forms, incl. NULL and empty */
call expect "SELECT ID FROM T WHERE NOT N IN (SELECT K FROM PICK) ORDER BY ID", "3 4", "leading NOT IN subquery"
call expect "SELECT ID FROM T WHERE NOT N NOT IN (SELECT K FROM PICK) ORDER BY ID", "1 2", "NOT x NOT IN subquery"
call expect "SELECT ID FROM T WHERE N NOT IN (SELECT K FROM PICKN) ORDER BY ID", "", "NOT IN subquery with NULL"
call expect "SELECT ID FROM T WHERE NOT (N NOT IN (SELECT K FROM PICKN)) ORDER BY ID", "1", "NOT (NOT IN subquery with NULL)"
call expect "SELECT ID FROM T WHERE N IN (SELECT K FROM PICK WHERE K > 99) ORDER BY ID", "", "IN empty subquery"
call expect "SELECT ID FROM T WHERE N NOT IN (SELECT K FROM PICK WHERE K > 99) ORDER BY ID", "1 2 3 4 5", "NOT IN empty subquery incl NULL row"
call expect "SELECT ID FROM T WHERE NOT N IN (SELECT K FROM PICK WHERE K > 99) ORDER BY ID", "1 2 3 4 5", "leading NOT IN empty subquery"
call expect "SELECT ID FROM T WHERE NOT N NOT IN (SELECT K FROM PICK WHERE K > 99) ORDER BY ID", "", "NOT x NOT IN empty subquery"

/* 3VL beyond IN: NOT over a comparison with NULL */
call expect "SELECT ID FROM T WHERE NOT (N = 1 OR N = 2) ORDER BY ID", "3 4", "NOT (comparison OR) with NULL row"
call expect "SELECT ID FROM T WHERE NOT (N <> 1) ORDER BY ID", "1", "NOT (N <> 1) excludes NULL row"

/* COUNT agrees with SELECT */
r = db2~execute("SELECT COUNT(*) FROM T WHERE NOT N IN (1, 2)")
call check cnt(r) = 2, "COUNT leading NOT IN:" cnt(r)
r = db2~execute("SELECT COUNT(*) FROM T WHERE N IN (SELECT K FROM PICK)")
call check cnt(r) = 2, "COUNT IN subquery:" cnt(r)
r = db2~execute("SELECT COUNT(*) FROM T WHERE NOT N IN (SELECT K FROM PICK)")
call check cnt(r) = 2, "COUNT leading NOT IN subquery:" cnt(r)

/* UPDATE / DELETE symmetry: same predicate, same rows */
call fresh "U"
call ok "UPDATE U SET N = 9 WHERE NOT N IN (1, 2)"
call expect "SELECT ID FROM U WHERE N = 9 ORDER BY ID", "3 4", "UPDATE leading NOT IN list"
call fresh "U"
call ok "UPDATE U SET N = 9 WHERE N NOT IN (SELECT K FROM PICK)"
call expect "SELECT ID FROM U WHERE N = 9 ORDER BY ID", "3 4", "UPDATE NOT IN subquery"
call fresh "U"
call ok "UPDATE U SET N = 9 WHERE U.N IN (1, 2)"
call expect "SELECT ID FROM U WHERE N = 9 ORDER BY ID", "1 2", "UPDATE qualified IN list"
call fresh "U"
call ok "DELETE FROM U WHERE NOT N IN (1, 2)"
call expect "SELECT ID FROM U ORDER BY ID", "1 2 5", "DELETE leading NOT IN list keeps rest"
call fresh "U"
call ok "DELETE FROM U WHERE NOT (N IN (1, 2))"
call expect "SELECT ID FROM U ORDER BY ID", "1 2 5", "DELETE NOT (IN list)"
call fresh "U"
call ok "DELETE FROM U WHERE NOT N IN (SELECT K FROM PICK)"
call expect "SELECT ID FROM U ORDER BY ID", "1 2 5", "DELETE leading NOT IN subquery"
call fresh "U"
call ok "DELETE FROM U WHERE N NOT IN (1, NULL)"
call expect "SELECT ID FROM U ORDER BY ID", "1 2 3 4 5", "DELETE NOT IN list with NULL deletes nothing"
call fresh "U"
call ok "DELETE FROM U WHERE U.N IN (1, 2)"
call expect "SELECT ID FROM U ORDER BY ID", "3 4 5", "DELETE qualified IN list"

if fails = 0 then say "ALL PASS not-in-3vl"
else say "FAILURES" fails
exit fails

fresh: procedure expose db2 fails
  parse arg name
  call ok "DROP TABLE" name
  call ok "CREATE TABLE" name "(ID INTEGER NOT NULL, N INTEGER, PRIMARY KEY (ID))"
  call ok "INSERT INTO" name "VALUES (1, 1)"
  call ok "INSERT INTO" name "VALUES (2, 2)"
  call ok "INSERT INTO" name "VALUES (3, 3)"
  call ok "INSERT INTO" name "VALUES (4, 4)"
  call ok "INSERT INTO" name "VALUES (5, NULL)"
  return
expect: procedure expose db2 fails
  parse arg sql, want, label
  r = db2~execute(sql)
  if r~status \= "SUCCESS" then do
    fails += 1; say "FAIL" label r~status r~message sql; return
  end
  got = ""
  do row over r~rows
    if got = "" then got = row["ID"]~string
    else got ||= " " || row["ID"]~string
  end
  if got == want then say "PASS" label
  else do; fails += 1; say "FAIL" label "want ["want"] got ["got"]"; end
  return
ok: procedure expose db2 fails
  parse arg sql
  r = db2~execute(sql)
  if r~status \= "SUCCESS" then do
    if sql~translate~startsWith("DROP TABLE") then return
    fails += 1; say "FAIL" sql r~status r~message
  end
  return
check: procedure expose fails
  parse arg cond, label
  if cond then say "PASS" label
  else do; fails += 1; say "FAIL" label; end
  return
cnt: procedure
  use arg r
  if r~status \= "SUCCESS" then return r~status
  if r~rows~items = 0 then return "<no rows>"
  do k over r~rows[1]~values~allIndexes
    return r~rows[1][k]
  end
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
