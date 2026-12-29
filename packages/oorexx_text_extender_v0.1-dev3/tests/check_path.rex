/* check_path.rex - the index path finds what a scan finds, whatever happens to the table.                    */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 28 Dec 2026.                                             */
/* usage: rexx tests/check_path.rex <folder to work in> [steps, 150 if none] [seed, 1 if none]                 */
/* Random changes: by SQL, in transactions kept and rolled back, by another program, with the table dropped   */
/* and made again. After each, a search that may use the path and the same search under NOT, which may not.   */
parse arg work steps seed .
if steps == '' then steps = 150
if seed == '' then seed = 1
call random 1, 2, seed
db = work'/path'seed'.sqlite'
engine = .SQLiteWritableDatabaseEngine~create(db)
sql = .NoSQLServerDB2Personality~new(engine, 'TOM')
call must "CREATE TABLE NOTES (ID INTEGER PRIMARY KEY, NOTE VARCHAR(400), QTY INTEGER)"
nextId = 1
call fill 400
tx = .TextExtender~new
tx~enableDatabase(.SQLFunctionRegistry)
c = tx~enableTextColumn(sql, 'NOTES', 'NOTE')
wrong = 0; asked = 0; used = 0; lost = 0
did = .StringTable~new
call compare 'start'
/* two cases too rare for chance, where a count of changes is overtaken before the next search.
   A refused transaction that searched: the count it saw never was. */
t = sql~transaction
do 3
  x = t~execute(insertion())
end
x = t~execute("SELECT ID FROM NOTES WHERE CONTAINS(NOTE, '""mouse""') = 1")
x = t~execute("INSERT INTO NOTES (ID,NOTE,QTY) VALUES (1,'twice',1)")
x = t~commit
if x~status == 'COMMITTED' then do; say 'FAIL a second row 1 was taken'; exit 1; end
do 8
  call must bone()
end
call compare 'a refused transaction, overtaken'
/* a table dropped and made again, with more changes than the old one ever had */
call must 'DROP TABLE NOTES'
call must "CREATE TABLE NOTES (ID INTEGER PRIMARY KEY, NOTE VARCHAR(400), QTY INTEGER)"
call fill 430
call compare 'dropped and made again, overtaken'
do step = 1 to steps
  k = random(1, 100)
  select
    when k <= 30 then do; what = 'insert'; call must insertion(); end
    when k <= 45 then do; what = 'update'; call must "UPDATE NOTES SET NOTE = '"sentence()"' WHERE ID =" random(1, nextId); end
    when k <= 55 then do; what = 'delete'; call must "DELETE FROM NOTES WHERE ID =" random(1, nextId); end
    when k <= 75 then do      /* a transaction, with a search in the middle, kept or not */
      what = 'commit'
      if random(1, 2) = 1 then what = 'rollback'
      if random(1, 4) = 1 then what = 'refused'
      t = sql~transaction
      do random(1, 4)
        x = t~execute(insertion())
      end
      x = t~execute("UPDATE NOTES SET QTY = 5 WHERE CONTAINS(NOTE, '""mouse""') = 1")
      x = t~execute("SELECT ID FROM NOTES WHERE CONTAINS(NOTE, '""mouse""') = 1")
      if what == 'refused' then x = t~execute("INSERT INTO NOTES (ID,NOTE,QTY) VALUES ("nextId - 1",'twice',1)")
      if what == 'rollback' then x = t~rollback
      else x = t~commit
    end
    when k <= 87 then do      /* another program writes to the file */
      what = 'outside'
      q = "UPDATE NOTES SET NOTE = '"sentence()"' WHERE ID <" random(1, 5)";" insertion()";" "DELETE FROM NOTES WHERE ID =" random(1, nextId)
      address system 'python3 -c "import sqlite3,sys; c=sqlite3.connect(sys.argv[1]); c.executescript(sys.argv[2]); c.commit()"' db '"'q'"'
      if rc \= 0 then do; say 'FAIL the other program' rc; exit 1; end
    end
    when k <= 92 then do; what = 'updateIndex'; x = tx~updateIndex('NOTES', 'NOTE'); end
    when k <= 96 then do
      what = 'prune'
      r = engine~pruneChangeJournal('NOTES', random(0, 5))
    end
    otherwise do
      what = 'drop'
      call must 'DROP TABLE NOTES'
      call must "CREATE TABLE NOTES (ID INTEGER PRIMARY KEY, NOTE VARCHAR(400), QTY INTEGER)"
      do random(1, 60)
        call must insertion()
      end
    end
  end
  if did~hasIndex(what) then did[what] = did[what] + 1
  else did[what] = 1
  /* not always looked at after a change, so that changes pile up */
  if random(1, 3) > 1 then call compare what
end
call compare 'the end'
line = ''
do w over did~allIndexes~sort
  line = line w did[w]
end
r = c~pathReport
say '  changes:'line
say '  the path was used for' used 'of' asked 'searches; the table was read' r['READS'] 'times for it'
if used < asked % 3 then do; say 'FAIL the path is hardly used'; wrong = wrong + 1; end
say word('PASS FAIL', 1 + (wrong > 0)) 'path, seed' seed':' asked 'searches,' wrong 'wrong'
exit wrong > 0

/* rows in small statements: a long one costs NoSQLServer the square of its length */
fill:
  parse arg todo
  do while todo > 0
    batch = min(10, todo)
    values = ''
    do batch
      values = values',('nextId",'"sentence()"',"random(1, 9)')'
      nextId = nextId + 1
    end
    call must 'INSERT INTO NOTES (ID,NOTE,QTY) VALUES' values~substr(2)
    todo = todo - batch
  end
  return
bone:
  nextId = nextId + 1
  return "INSERT INTO NOTES (ID,NOTE,QTY) VALUES ("nextId - 1",'A bone.',5)"
insertion:
  nextId = nextId + 1
  return "INSERT INTO NOTES (ID,NOTE,QTY) VALUES ("nextId - 1",'"sentence()"',"random(1, 9)")"
sentence: procedure
  nouns = 'mouse mice cat dog disk printer letter bone volume book',
          'river stone lamp table window garden road bridge ship train cloud field horse apple bread wheel clock',
          'chair coat hammer nail rope sail tower market farmer teacher doctor soldier singer painter candle bottle',
          'basket ladder mirror carpet pillow blanket kettle spoon fork plate glass knife button needle thread'
  verbs = 'chased saw ate moved printed lost found'
  out = 'The' word(nouns, random(1, nouns~words)) word(verbs, random(1, 7)) 'the' word(nouns, random(1, nouns~words))'.'
  do random(0, 2)
    out = out 'A' word(nouns, random(1, nouns~words)) word(verbs, random(1, 7)) 'nothing.'
  end
  return out
must:
  parse arg mq
  mr = sql~execute(mq)
  /* the engine refuses a write when another program changed the table since its snapshot; look again, once */
  if mr~message~pos('Conflicting SQLite table rows') > 0 then do
    g = engine~generation('NOTES')
    mr = sql~execute(mq)
  end
  if mr~status \== 'SUCCESS' then do; say 'FAIL' mq~left(200) '--' mr~status mr~message; exit 1; end
  return
compare:
  parse arg after
  do a over .Array~of("CONTAINS(NOTE, '""mouse""') = 1", "NO_OF_MATCHES(NOTE, '""disk"" & ""cat""') > 0", "CONTAINS(NOTE, 'SYNONYM FORM OF ""volume""') = 1", "1 = DB2TX.CONTAINS(NOTE, '""dog"" & NOT ""cat""')", "QTY > 4 AND RANK(NOTE, '""bone""') > 0.0")
    one = sql~execute('SELECT ID, NOTE, QTY FROM NOTES WHERE' a)
    two = sql~execute('SELECT ID, NOTE, QTY FROM NOTES WHERE NOT (NOT ('a'))')
    asked = asked + 1
    if one~accessPath == 'SQLITE_NATIVE_PROVIDER_ROWIDS' then used = used + 1
    if two~accessPath == 'SQLITE_NATIVE_PROVIDER_ROWIDS' then do; say 'FAIL the path was used under NOT'; exit 1; end
    if list(one) == list(two) then iterate
    wrong = wrong + 1
    if wrong <= 5 then say 'WRONG step' step 'after' after':' a '-- path' list(one)~left(200) '-- scan' list(two)~left(200)
  end
  return
list: procedure
  use arg r
  if r~status \== 'SUCCESS' then return r~status r~message
  out = ''
  do row over r~rows
    out = out row['ID']':'row['QTY']
  end
  return out
::requires 'NoSQLServerSQLiteWritable.cls'
::requires 'NoSQLServerDB2Personality.cls'
::requires 'TextExtender.cls'
