/* Guard the real SQLPort publication method with a deliberately tiny backend.
 * This tests staged completeness/CAS boundary, not actual SQLite durability.
 */
raw = .table~new
raw['name'] = 'OBS'
raw['columns'] = .array~new
do spec over .array~of('A TEXT','B INTEGER')
  col = .table~new
  col['name'] = spec~word(1)
  col['type'] = spec~word(2)
  raw['columns']~append(col)
end
definition = .TableDefinition~new(raw)
port = .StagingSQLPort~new
call seed port
ignore = port~publish('OBS',1,5,2,definition)
call check port~backend~commits = 1, 'completed snapshot published exactly once'

missing = .StagingSQLPort~new
call seed missing
ignore = missing~removeChunk('OBS',1,'B',3)
call mustReject missing,1,5,2,definition,'missing chunk'
call check missing~backend~commits = 0, 'missing chunk never published'

truncated = .StagingSQLPort~new
call seed truncated
ignore = truncated~setChunk('OBS',1,'A',2,'P|1|H33')
call mustReject truncated,1,5,2,definition,'short chunk'
call check truncated~backend~commits = 0, 'short chunk never published'

malformed = .StagingSQLPort~new
call seed malformed
ignore = malformed~setChunk('OBS',1,'B',1,'D|2|1|H31|1|9')
call mustReject malformed,1,5,2,definition,'corrupt dictionary'
call check malformed~backend~commits = 0, 'corrupt chunk never published'

call mustReject port,1,'0); DROP TABLE OBS;--',2,definition,'SQL integer injection'
call mustReject port,1,5,0,definition,'zero block size'
call mustReject port,1,5,2,.nil,'missing relation definition'
call check port~backend~commits = 1,'invalid publication never reached backend'

say 'PASS SQLPort staged completeness, SQL integer guards, failure isolation'
exit 0

check: procedure
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  return
mustReject: procedure
  use strict arg port,version,rowCount,blockSize,definition,label
  signal on syntax name rejected
  ignore=port~publish('OBS',version,rowCount,blockSize,definition)
  signal off syntax
  say 'FAIL SQLPort accepted' label
  exit 1
rejected:
  signal off syntax
  return
seed: procedure
  use strict arg port
  do col over .array~of('A','B')
    do chunk=1 to 3
      data=.array~new
      last=2
      if chunk=3 then last=1
      do i=1 to last
        if col='A' then data~append('station-' || (chunk-1)*2+i)
        else data~append((chunk-1)*2+i)
      end
      ignore = port~setChunk('OBS',1,col,chunk,.NoSQLColumnarCodec~encode(data))
    end
  end
  return

::class TinySQLBackend public
::attribute commits
::method init
  self~commits=0
::method execute
  use strict arg sql
  if sql~translate~left(15) = 'INSERT INTO CSM' then self~commits += 1
  rs=.DatabaseResult~new
  rs~affectedRows=1
  return rs
::class StagingSQLPort subclass NoSQLColumnarSQLPort public
::attribute fragments
::method init
  self~init:super(.TinySQLBackend~new)
  self~fragments=.table~new
::method setChunk
  use strict arg name,version,col,chunk,payload
  self~fragments[name~translate || '|' || version || '|' || col~translate || '|' || chunk] = payload
  return .true
::method removeChunk
  use strict arg name,version,col,chunk
  self~fragments~remove(name~translate || '|' || version || '|' || col~translate || '|' || chunk)
  return .true
::method read
  use strict arg name,version,col,chunk
  return self~fragments[name~translate || '|' || version || '|' || col~translate || '|' || chunk]
::method manifest
  return .nil
::requires "../src/NoSQLServerColumnar.cls"
