/* Local draft model. No publication or policy authority. */
::class BrandDrafts public
::method init
  expose drafts
  drafts = .directory~new
::method validId
  use arg id
  return id~length > 0 & id~length <= 48 & verify(id,'abcdefghijklmnopqrstuvwxyz0123456789-') = 0
::method save
  expose drafts
  use arg id, name, expected
  if \self~validId(id) then return 'INVALID_ID'
  if name = '' | name~length > 80 | verify(name,'20'x || xrange('21'x,'7e'x)) \= 0 then return 'INVALID_NAME'
  if \expected~datatype('W') then return 'INVALID_REVISION'
  revision = 0
  if drafts~hasIndex(id) then do
    prior = drafts[id]
    revision = prior['revision']
  end
  if expected \= revision then return 'CONFLICT'
  record = .directory~new
  record['id'] = id
  record['name'] = name
  record['revision'] = revision + 1
  record['state'] = 'DRAFT'
  drafts[id] = record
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
