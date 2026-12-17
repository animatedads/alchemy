/* Persistent FILE engine SQLPort qualification. Run in a disposable root. */
parse arg root
if root = '' then do
  say 'FAIL disposable database root required'
  exit 1
end
engine = .FileDatabaseEngine~new(root)
raw = .table~new
raw['name'] = 'OBS'
raw['columns'] = .array~new
do spec over .array~of('A TEXT','B INTEGER')
  col = .table~new
  col['name'] = spec~word(1)
  col['type'] = spec~word(2)
  col['nullable'] = .true
  raw['columns']~append(col)
end
definition = .TableDefinition~new(raw)
rows = .array~new
do i=1 to 5
  vals = .table~new
  vals['A'] = 'station-' || i
  vals['B'] = i
  rows~append(.DatabaseRow~new(vals))
end
port = .NoSQLColumnarSQLPort~new(engine)
table = .NoSQLColumnarTable~new('OBS',definition,port,2)
call check table~publishRows(rows) = 1, 'initial publication'
/* A new engine reads the actual durable files. */
reopened = .FileDatabaseEngine~new(root)
readerPort = .NoSQLColumnarSQLPort~new(reopened)
reader = .NoSQLColumnarTable~new('OBS',definition,readerPort,2)
call check reader~rowCount = 5, 'restart row count'
call check reader~readRows[5]['A'] == 'station-5', 'restart final chunk'
call check reader~readRows[1]['B'] == '1', 'restart numeric value'
/* An incomplete next generation must leave the old manifest readable. */
ignore = readerPort~begin('OBS',2)
ignore = readerPort~write('OBS',2,'A',1,'P|2|H61|H62')
signal on syntax name rejected
ignore = readerPort~publish('OBS',2,5,2,definition)
signal off syntax
say 'FAIL incomplete generation accepted'
exit 1
rejected:
signal off syntax
again = .FileDatabaseEngine~new(root)
checkPort = .NoSQLColumnarSQLPort~new(again)
call check checkPort~manifest('OBS')['generation'] = 1, 'failed stage preserves manifest'
call check .NoSQLColumnarTable~new('OBS',definition,checkPort,2)~readRows[5]['A'] == 'station-5', 'old snapshot remains readable'
/* Re-publishing an already active generation must be rejected. */
signal on syntax name stale
ignore = checkPort~publish('OBS',1,5,2,definition)
signal off syntax
say 'FAIL stale generation accepted'
exit 1
stale:
signal off syntax
call check checkPort~manifest('OBS')['generation'] = 1, 'stale publication preserves manifest'
/* A separate relation exercises a successful generation transition. */
second = .NoSQLColumnarTable~new('OBS2',definition,checkPort,2)
call check second~publishRows(rows) = 1, 'second relation initial generation'
oldManifest = checkPort~manifest('OBS2')
call check second~publishRows(rows) = 2, 'second generation'
call check checkPort~read('OBS2',oldManifest['generation'],'A',3) == 'P|1|H73746174696F6E2D35', 'old generation retained'
/* A stale conditional update must not change the active manifest. */
staleResult = again~execute('UPDATE CSM_OBS2 SET row_count = 99 WHERE id = 1 AND generation = 0')
call check staleResult~status = .Error~SUCCESS, 'conditional update status'
call check staleResult~affectedRows = 0, 'stale conditional update rejected'
call check checkPort~manifest('OBS2')['rowCount'] = 5, 'stale update leaves manifest intact'
say 'PASS persistent FILE SQLPort restart, incomplete stage, stale publication'
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  return
::requires "../src/NoSQLServerColumnar.cls"
