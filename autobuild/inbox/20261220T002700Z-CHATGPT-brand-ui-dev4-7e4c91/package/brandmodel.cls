/* Single-process draft store. Optional journal enables restart recovery.
   A malformed journal stops startup. Only one process may own a journal. */
::class BrandDrafts public
::method init
  expose drafts journal storageFailed
  storageFailed = .false
  use arg journal = ''
  drafts = .directory~new
  if journal == '' then return
  if stream(journal,'c','query exists') == '' then return
  status = stream(journal,'c','open read')
  if status \== 'READY:' then raise syntax 40.900 array('Cannot open draft journal')
  do while lines(journal) > 0
    entry = linein(journal)
    parse var entry id revision encoded marker extra
    if marker \== 'END' | extra \== '' then
      raise syntax 40.900 array('Incomplete draft journal record')
    if encoded == '' | encoded~length // 2 \= 0 | verify(encoded,'0123456789ABCDEF') \= 0 then
      raise syntax 40.900 array('Invalid draft journal encoding')
    name = x2c(encoded)
    if revision \== (self~currentRevision(id) + 1) then
      raise syntax 40.900 array('Invalid draft journal revision')
    if \self~validId(id) | \self~validName(name) then
      raise syntax 40.900 array('Invalid draft journal record')
    self~store(id,name,revision)
  end
  call stream journal,'c','close'
::method validId
  use arg id
  return id~length > 0 & id~length <= 48 & verify(id,'abcdefghijklmnopqrstuvwxyz0123456789-') = 0
::method validName
  use arg name
  return name \== '' & name~length <= 80 & verify(name,xrange('20'x,'7e'x)) = 0
::method currentRevision
  expose drafts
  use arg id
  if \drafts~hasIndex(id) then return 0
  prior = drafts[id]
  return prior['revision']
::method store private
  expose drafts
  use arg id,name,revision
  record = .directory~new
  record['id'] = id
  record['name'] = name
  record['revision'] = revision
  record['state'] = 'DRAFT'
  drafts[id] = record
::method save
  expose journal storageFailed
  if storageFailed then return 'STORAGE_ERROR'
  use arg id,name,expected
  if \self~validId(id) then return 'INVALID_ID'
  if \self~validName(name) then return 'INVALID_NAME'
  if \expected~datatype('W') then return 'INVALID_REVISION'
  revision = self~currentRevision(id)
  if expected \= revision then return 'CONFLICT'
  next = revision + 1
  if journal \== '' then do
    status = stream(journal,'c','open write append')
    if status \== 'READY:' then do
      storageFailed = .true
      return 'STORAGE_ERROR'
    end
    failed = lineout(journal,id || ' ' || next || ' ' || c2x(name) || ' END')
    status = stream(journal,'c','close')
    if failed \= 0 | status \== 'READY:' then do
      storageFailed = .true
      return 'STORAGE_ERROR'
    end
  end
  self~store(id,name,next)
  return 'SAVED'
::method get
  expose drafts
  use arg id
  if \drafts~hasIndex(id) then return .nil
  return drafts[id]~copy
::method ids
  expose drafts
  return drafts~allIndexes
::method publish
  return 'DENIED'
