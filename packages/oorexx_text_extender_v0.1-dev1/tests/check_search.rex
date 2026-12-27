/* check_search.rex - every line of tests/cases.txt through SQL.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
/* usage: rexx tests/check_search.rex <package folder> <folder to work in> [db2]                                 */
parse arg pkg work how .
engine = .FileDatabaseEngine~new(work)
if how == 'db2' then sql = .NoSQLServerDB2Personality~new(engine, 'TOM')
else sql = .NoSQLServerSQL~new(engine)
s = .Stream~new(pkg'/examples/sample.sql')
do while s~lines > 0
  r = sql~execute(s~linein)
  if r~status \== 'SUCCESS' then call fail r~message
end
s~close
tx = .TextExtender~new
tx~enableDatabase(.SQLFunctionRegistry)
tx~addThesaurus('mine', pkg'/examples/terms.txt')
c = tx~enableTextColumn(sql, 'sample', 'note')
if c~index~items \= 10 then call fail 'indexed' c~index~items 'texts, not 10'
bad = 0
n = 0
s = .Stream~new(pkg'/tests/cases.txt')
do while s~lines > 0
  line = s~linein
  if line~strip == '' | line~left(1) == '#' then iterate
  n = n + 1
  p = line~lastPos('=>')
  q = line~left(p - 1)~strip
  want = line~substr(p + 2)~strip
  lit = "'" || q~changeStr("'", "''") || "'"
  r = sql~execute('SELECT id, HIGHLIGHT(note,' lit') AS h FROM sample WHERE CONTAINS(note,' lit') = 1 ORDER BY id')
  if want~left(1) == '!' then do
    if r~status == 'SUCCESS' then call miss q, 'was answered, not refused'
    else if r~message~pos(want~substr(2)~strip) = 0 then call miss q, 'was refused with:' r~message
    iterate
  end
  if r~status \== 'SUCCESS' then do
    call miss q, 'failed:' r~message
    iterate
  end
  got = ''
  do row over r~rows
    got = got row['id']
  end
  parse var want ids '|' text
  if got~space \== ids~space then call miss q, 'found' got~space 'and should find' ids~space
  else if text \== '' then if r~rows[1]['h'] \== text~strip then call miss q, 'shows' r~rows[1]['h']
end
s~close
/* a row changed, added or gone since the index was made is answered from what it says now */
call do_ "INSERT INTO sample (id,subject,note) VALUES (12,'late','Mice again.')"
call do_ "UPDATE sample SET note='Nothing.' WHERE id=2"
call ids 'after a change', "SELECT id FROM sample WHERE CONTAINS(note, '""mouse""') = 1 ORDER BY id", '1 12'
if tx~updateIndex('sample', 'note') \== '2 1' then call miss 'updateIndex', 'did not add 2 and remove 1'
call ids 'after the update', "SELECT id FROM sample WHERE CONTAINS(note, '""mouse""') = 1 ORDER BY id", '1 12'
/* the other functions, and where a function can stand */
call ids 'DB2TX.', "SELECT id FROM sample WHERE DB2TX.CONTAINS(note, '""book""') = 1", '6'
call ids 'alias', "SELECT s.id AS id FROM sample s WHERE CONTAINS(s.note, '""book""') = 1", '6'
call ids 'REFINE', "SELECT id FROM sample WHERE CONTAINS(note, REFINE('""dog"" | ""cat""', '""bark""')) = 1", '6'
call ids 'NO_OF_MATCHES', "SELECT id FROM sample WHERE NO_OF_MATCHES(note, '""dog"", ""cat""') = 2 ORDER BY id", '7 8 9 10'
call ids 'RANK', "SELECT id, RANK(note, '""mouse""') AS r FROM sample WHERE CONTAINS(note, '""mouse""') = 1 ORDER BY r DESC", '12 1'
call ids 'RANK() OVER', "SELECT id, RANK() OVER (ORDER BY id) AS rk FROM sample WHERE id < 3", '1 2'
call ids 'no index', "SELECT id FROM sample WHERE CONTAINS(subject, '""dog""') = 1", '!not enabled'
call ids 'arguments', "SELECT id FROM sample WHERE CONTAINS(note) = 1", '!requires 2 arguments'
call do_ "DELETE FROM sample WHERE CONTAINS(note, '""book""') = 1"
call ids 'after DELETE', "SELECT id FROM sample WHERE CONTAINS(note, '""book""') = 1", ''
tx~disableDatabase(.SQLFunctionRegistry)
call ids 'disabled', "SELECT id FROM sample WHERE CONTAINS(note, '""dog""') = 1", '!Unsupported SQL function'
say word('PASS FAIL', 1 + (bad > 0)) 'search' how':' n 'arguments and 15 statements,' bad 'wrong'
exit bad > 0

do_:
  parse arg dq
  dr = sql~execute(dq)
  if dr~status \== 'SUCCESS' then call miss dq, dr~message
  return
ids:
  use arg iw, iq, iwant
  ir = sql~execute(iq)
  if iwant~left(1) == '!' then do
    if ir~status == 'SUCCESS' then call miss iw, 'was answered'
    else if ir~message~pos(iwant~substr(2)) = 0 then call miss iw, 'was refused with:' ir~message
    return
  end
  if ir~status \== 'SUCCESS' then do
    call miss iw, ir~message
    return
  end
  igot = ''
  do irow over ir~rows
    igot = igot irow['id']
  end
  if igot~space \== iwant then call miss iw, 'gave' igot~space 'and should give' iwant
  return
miss:
  use arg mw, mt
  bad = bad + 1
  say 'WRONG' mw '--' mt
  return
fail:
  parse arg ft
  say 'FAIL' ft
  exit 1

::requires 'NoSQLServer.cls'
::requires 'NoSQLServerDB2Personality.cls'
::requires 'TextExtender.cls'
