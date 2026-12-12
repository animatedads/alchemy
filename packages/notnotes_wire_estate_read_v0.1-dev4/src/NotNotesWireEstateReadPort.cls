/* NotNotes Wire read projection: no direct Document, MiniNotesApp, trust, or
 * SecurityManager objects cross this consumer boundary. Depends on the
 * accepted NotNotesUiReadModel (secure read surface contract). */
::class NotNotesWireEstateReadPort public
::attribute viewRevision get

::method init
  expose client model viewRevision pageStart pageSize
  use strict arg trustedReadClient
  if trustedReadClient == .nil then raise syntax 88.900 array('trusted NOTNOTES.READ facade required')
  client = trustedReadClient
  model = .NotNotesUiReadModel~new(client)
  viewRevision = 0
  pageStart = 0
  pageSize = 50

/* Trusted host lifecycle: call on WebSocket close, revoked authentication,
 * changed session or transport teardown. This is NOT exposed as a browser
 * semantic action; a cached successful read is never a permanent grant. */
::method invalidate
  expose client model viewRevision pageStart pageSize
  model = .NotNotesUiReadModel~new(client)
  pageStart = 0
  pageSize = 0
  viewRevision = viewRevision + 1
  return .true

::method page
  expose model viewRevision pageStart pageSize
  use strict arg start = 0, count = 50
  ok = model~refresh(start,count)
  viewRevision = viewRevision + 1
  if ok then do
    pageStart = start
    pageSize = count
  end
  else do
    pageStart = 0
    pageSize = 0
  end
  return ok

::method choose
  expose model viewRevision
  use strict arg key, identity
  ok = model~choose(key,identity)
  viewRevision = viewRevision + 1
  return ok

::method snapshot
  expose model viewRevision pageStart pageSize
  snap = .Directory~new
  snap['contract'] = 'NOTNOTES.WIRE.ESTATE_READ/1'
  snap['viewRevision'] = viewRevision
  snap['state'] = model~state
  snap['offset'] = pageStart
  snap['limit'] = pageSize
  snap['totalCount'] = model~total
  snap['selectedKey'] = ''
  snap['rows'] = .Array~new
  snap['detail'] = .nil
  if model~state \== 'READY' then return snap
  do source over model~entries
    row = .Directory~new
    row['key'] = source['KEY']
    row['identity'] = source['IDENTITY']
    if source~hasIndex('TITLE') then row['title'] = source['TITLE']
    if source~hasIndex('FORM') then row['type'] = source['FORM']
    if source~hasIndex('STATUS') then row['status'] = source['STATUS']
    if source~hasIndex('REVISION') then row['revision'] = source['REVISION']
    snap['rows']~append(row)
  end
  selected = model~current
  if selected \== .nil then do
    detail = .Directory~new
    detail['key'] = selected['KEY']
    detail['identity'] = selected['IDENTITY']
    if selected~hasIndex('TITLE') then detail['title'] = selected['TITLE']
    if selected~hasIndex('FORM') then detail['type'] = selected['FORM']
    if selected~hasIndex('STATUS') then detail['status'] = selected['STATUS']
    snap['selectedKey'] = selected['KEY']
    snap['detail'] = detail
  end
  return snap

/* Wire actions are names, not arbitrary ooRexx method dispatch.
 * READ.PAGE and SELECT_DOCUMENT are the only supported actions. */
::method perform
  use strict arg action, detail = .nil
  out = .Directory~new
  out['ok'] = .false
  out['status'] = 'ACTION_DENIED'
  if detail == .nil then detail = .Directory~new
  if \detail~isA(.Directory) then return out
  select
    when action == 'NOTNOTES.READ.PAGE' then do
      start = detail['start']; count = detail['count']
      if start == .nil | count == .nil then do
        out['status'] = 'BAD_RANGE'
        return out
      end
      out['ok'] = self~page(start,count)
    end
    when action == 'NOTNOTES.SELECT_DOCUMENT' then do
      key = detail['key']; identity = detail['identity']
      if key == .nil | identity == .nil then do
        out['status'] = 'IDENTITY_REQUIRED'
        return out
      end
      out['ok'] = self~choose(key,identity)
    end
    otherwise return out
  end
  if out['ok'] then out['status'] = 'READY'
  else do
    view = self~snapshot
    out['status'] = view['state']
  end
  return out

::requires 'NotNotesUiReadModel.cls'
