/* check_two_keys.rex - a table whose key has two columns: its first column is not the rowid.                 */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 Dec 2026.  usage: rexx tests/check_two_keys.rex <folder> */
parse arg work
engine = .SQLiteWritableDatabaseEngine~create(work'/two.sqlite')
sql = .NoSQLServerDB2Personality~new(engine, 'TOM')
call must "CREATE TABLE NOTES (BOOK INTEGER NOT NULL, PAGE INTEGER NOT NULL, NOTE VARCHAR(200), PRIMARY KEY (BOOK, PAGE))"
do book = 1 to 10
  values = ''
  do page = 1 to 10
    text = 'Nothing here.'
    if page = book then text = 'The mice came.'
    values = values",("book","page",'"text"')"
  end
  call must 'INSERT INTO NOTES (BOOK,PAGE,NOTE) VALUES' values~substr(2)
end
tx = .TextExtender~new
tx~enableDatabase(.SQLFunctionRegistry)
c = tx~enableTextColumn(sql, 'NOTES', 'NOTE')
bad = 0
call count "CONTAINS(NOTE, '""mouse""') = 1", 10
call must "INSERT INTO NOTES (BOOK,PAGE,NOTE) VALUES (3,99,'One mouse more.')"
call count "CONTAINS(NOTE, '""mouse""') = 1", 11
call count "BOOK = 3 AND CONTAINS(NOTE, '""mouse""') = 1", 2
say word('PASS FAIL', 1 + (bad > 0)) 'two-column key: 3 searches,' bad 'wrong'
exit bad > 0
must:
  parse arg q
  r = sql~execute(q)
  if r~status \== 'SUCCESS' then do; say 'FAIL' q~left(100) r~message; exit 1; end
  return
count:
  parse arg where, want
  r = sql~execute('SELECT BOOK, PAGE FROM NOTES WHERE' where)
  if r~status == 'SUCCESS' then if r~rows~items = want then return
  bad = bad + 1
  say 'WRONG' where 'gave' r~status r~message r~rows~items 'and should give' want
  return
::requires 'NoSQLServerSQLiteWritable.cls'
::requires 'NoSQLServerDB2Personality.cls'
::requires 'TextExtender.cls'
