/* check_save.rex - an index on disk: the same answers, never a missing row, and a bad file is not used.      */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  usage: rexx tests/check_save.rex <folder to work in>     */
parse arg work .
bad = 0; n = 0
file = work'/notes.tx'
call SysMkDir work'/db'
sql = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work'/db'))
call do_ "CREATE TABLE notes (id INTEGER PRIMARY KEY, note VARCHAR(400))"
nl = '0A'x
texts = .Array~of('Two mice chased the cat. The disk failed.', 'E 1 1', 'D 9 9 9', 'T L|x', 'semi;colon | bar', 'A dog.' || nl || nl || 'New paragraph; a mouse.', "Tom's dog")
do i = 1 to texts~items
  call do_ "INSERT INTO notes (id,note) VALUES ("i",'"texts[i]~changeStr("'", "''")"')"
end
tx = .TextExtender~new; tx~enableDatabase(.SQLFunctionRegistry)
c = tx~enableTextColumn(sql, 'notes', 'note', 'LINGUISTIC', file)
call same 'first', c~origin~word(1) SysFileExists(file), 'made 1'
asked = .Array~of('"mouse"', '"dog"', '"%o%"', '"dog" IN SAME PARAGRAPH AS "mouse"', '"mice" IN SAME SENTENCE AS "cat"', 'PRECISE FORM OF "Tom''s"', '"semi"')
before = answers(tx, sql, asked)
/* another start: read back, and the same */
tx2 = again(tx)
c = tx2~enableTextColumn(sql, 'notes', 'note', 'LINGUISTIC', file)
call same 'second', c~origin~word(1), 'read'
call same 'same answers', answers(tx2, sql, asked), before
/* rows that came, changed and went while nobody was looking */
call do_ "INSERT INTO notes (id,note) VALUES (20,'Mice came later.')"
call do_ "UPDATE notes SET note='No rodent here.' WHERE id=1"
call do_ "DELETE FROM notes WHERE id=6"
tx3 = again(tx2)
c = tx3~enableTextColumn(sql, 'notes', 'note', 'LINGUISTIC', file)
call same 'read again', c~origin~word(1), 'read'
call same 'no row is missed', ids("SELECT id FROM notes WHERE CONTAINS(note, '""mouse""') = 1"), '20'
call same 'nothing old is left', tx3~searchResult('notes', 'note', '"disk"')~items c~index~items c~index~hasTerm('L|chase'), '0 7 0'
/* and it equals one made from nothing */
fresh = .TextIndex~new(tx3~language)
do t over c~index~texts~sort
  x = fresh~add(t)
end
do kind over 'P N L'~subWords
  call same 'terms' kind, c~index~words(kind)~sort~makeString('L', ' '), fresh~words(kind)~sort~makeString('L', ' ')
end
/* files that must not be used: cut at many places, of another type, of another dictionary, not an index */
s = .Stream~new(file); whole = s~charIn(1, s~chars); s~close
used = 0
do cut = 1 to whole~length - 1 by max(1, whole~length % 60)
  if usable(whole~left(cut), work, tx~language, .false) then used = used + 1
end
call same 'cut files used', used, 0
call same 'whole file used', usable(whole, work, tx~language, .false), 1
call same 'the other type', usable(whole, work, tx~language, .true) .TextIndex~lastReason, '0 it is of the other index type'
call same 'another dictionary', usable(whole~changeStr(tx~language~fingerprint, 'x'), work, tx~language, .false) .TextIndex~lastReason, '0 it was made with another dictionary or another version'
call same 'not an index', usable('hello', work, tx~language, .false), 0
/* a bad file is replaced by a good one, and the search is right */
s = .Stream~new(file); s~open('write replace'); s~charout(whole~left(whole~length % 2)); s~close
tx4 = again(tx3)
c = tx4~enableTextColumn(sql, 'notes', 'note', 'LINGUISTIC', file)
call same 'made new', c~origin~word(1) ids("SELECT id FROM notes WHERE CONTAINS(note, '""mouse""') = 1"), 'made 20'
call same 'and saved', .TextIndex~load(file, tx~language) \== .nil, 1
call SysFileTree work'/*.part', 'half.', 'FO'
call same 'no half file', half.0, 0
/* the limit has a name and is kept */
call same 'long argument', limited(tx4, .TextArgument~MAXLENGTH) limited(tx4, .TextArgument~MAXLENGTH + 1), '1 0'
say word('PASS FAIL', 1 + (bad > 0)) 'save:' n 'checks,' bad 'wrong'
exit bad > 0
do_:
  parse arg dq
  dr = sql~execute(dq)
  if dr~status \== 'SUCCESS' then do; say 'FAIL' dq dr~message; exit 1; end
  return
ids:
  use arg iq
  ir = sql~execute(iq); got = ''
  do irow over ir~rows; got = got irow['id']; end
  return got~strip
same:
  use arg sw, sg, sx
  n = n + 1
  if sg~string == sx~string then return
  bad = bad + 1
  say 'WRONG' sw '-- gave' sg~string~left(300) 'and should give' sx~string~left(300)
  return
::routine again
  use arg old
  old~disableDatabase(.SQLFunctionRegistry)
  return .TextExtender~new~enableDatabase(.SQLFunctionRegistry)
::routine answers
  use arg tx, sql, asked
  out = ''
  do q over asked
    do h over tx~searchResult('notes', 'note', q)
      out = out || h['RANK'] h['MATCHES'] h['TEXT']~length '/'
    end
    out = out || q || '|'
  end
  return out
::routine usable
  use arg data, work, language, precise
  f = work'/try.tx'
  s = .Stream~new(f); s~open('write replace'); s~charout(data); s~close
  return .TextIndex~load(f, language, precise) \== .nil
::routine limited
  use arg tx, length
  signal on syntax
  a = tx~argument('"' || copies('a', length - 2) || '"')
  return 1
syntax:
  return 0
::requires 'NoSQLServer.cls'
::requires 'TextExtender.cls'
