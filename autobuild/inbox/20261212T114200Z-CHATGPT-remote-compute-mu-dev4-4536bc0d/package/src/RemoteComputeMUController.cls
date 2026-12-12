/* Remote Compute MU native execution coordinator v0.1-dev4.
 * Architecture: Tom Dyer. Implementation: ChatGPT, 2026-12-12.
 * No new placement authority or provider credentials are supplied here.
 * An authoritative digest provider, separate placement and WLU checkers, CAS durable
 * journal, Storage Fabric facade, and provider MUST be injected.
 * A journal CAS must be replicated/fenced by the estate; local in-memory
 * journal used by tests is not production storage.
 * IMPORTANT: provider submit must be keyed by dispatchKey and reconcile
 * ambiguous submissions; no repeated submit follows SUBMITTING.
 */
::class RemoteComputeMUController public
::method module_version class
  return '0.1-dev4'
::method module_lastChanged class
  return '2026-12-12'
::method init
  expose journal placement entitlement storage provider identity
  use strict arg journal=.nil, placement=.nil, entitlement=.nil, storage=.nil, provider=.nil, identity=.nil

::method dispatch
  expose journal placement entitlement storage provider identity
  use strict arg fields
  test=self~validate(fields)
  if test \== 'OK' then return self~reply(test)
  if journal==.nil | placement==.nil | entitlement==.nil | storage==.nil | provider==.nil | identity==.nil then return self~reply('DEPENDENCY_NOT_BOUND')
  id=fields['jobId']
  fingerprint=identity~fingerprint(fields)
  dispatchKey=identity~dispatchKey(fields)
  if \self~isDigest(fingerprint) | \self~isDigest(dispatchKey) then return self~reply('UNTRUSTED_IDENTITY_DIGEST')
  old=journal~read(id)
  if old \== .nil then do
    if \self~validRecord(old,id) then return self~reply('BAD_JOURNAL_RECORD')
    if old['fingerprint'] \== fingerprint then return self~reply('JOB_ID_CONFLICT')
    return self~reply(old['state'],old)
  end
  if entitlement~check(fields['entitlement'],fields) \== 'ALLOW' then return self~reply('WLU_DENIED')
  if placement~check(fields['lease'],fields) \== 'ALLOW' then return self~reply('PLACEMENT_DENIED')
  if storage~inputReady(fields['inputRef']) \== 'READY' then return self~reply('INPUT_NOT_DURABLE')
  rec=.Directory~new
  rec['jobId']=id; rec['fingerprint']=fingerprint
  rec['dispatchKey']=dispatchKey; rec['backend']=fields['backend']
  rec['outputRef']=fields['outputRef']; rec['remoteId']=''
  rec['state']='ACCEPTED'; rec['revision']=0
  if journal~compareAndWrite(id,-1,rec) \== 'DURABLE' then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
  /* Recheck exact upstream eligibility just before committing to an effect. */
  if entitlement~check(fields['entitlement'],fields) \== 'ALLOW' | placement~check(fields['lease'],fields) \== 'ALLOW' | storage~inputReady(fields['inputRef']) \== 'READY' then do
    if \self~advance(rec,'HELD') then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
    return self~reply('HELD',rec)
  end
  if \self~advance(rec,'SUBMITTING') then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
  /* A crash or exception beyond this point leaves SUBMITTING, not ACCEPTED.
     A provider reply is not assumed reliable: only confirmed exact identity
     can advance the journal; otherwise the state is UNCERTAIN. */
  answer=provider~submit(fields,dispatchKey)
  if \answer~isA(.Directory) then return self~uncertain(rec)
  if answer['outcome'] \== 'SUBMITTED' then return self~uncertain(rec)
  if answer['dispatchKey'] \== dispatchKey then return self~uncertain(rec)
  if \self~isSafeId(answer['remoteId']) then return self~uncertain(rec)
  rec['remoteId']=answer['remoteId']
  if \self~advance(rec,'SUBMITTED') then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
  return self~reply('SUBMITTED',rec)

::method recover
  expose journal provider storage
  use strict arg id
  if \self~isSafeId(id) then return self~reply('BAD_JOB_ID')
  if journal==.nil | provider==.nil | storage==.nil then return self~reply('DEPENDENCY_NOT_BOUND')
  rec=journal~read(id)
  if rec==.nil then return self~reply('UNKNOWN_JOB')
  if \self~validRecord(rec,id) then return self~reply('BAD_JOURNAL_RECORD')
  if rec['state']=='COMMITTING' then do
    /* Read-only Storage Fabric receipt lookup, never a second commit. */
    receipt=storage~reconcileOutput(rec['outputRef'],rec['dispatchKey'])
    if \receipt~isA(.Directory) then return self~reply('COMMITTING',rec)
    if receipt['outcome'] \== 'COMMITTED' | receipt['dispatchKey'] \== rec['dispatchKey'] then return self~reply('COMMITTING',rec)
    if \self~advance(rec,'SUCCEEDED') then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
    return self~reply('SUCCEEDED',rec)
  end
  if rec['state'] \== 'SUBMITTING' & rec['state'] \== 'UNCERTAIN' then return self~reply(rec['state'],rec)
  answer=provider~reconcile(rec['dispatchKey'])
  if \answer~isA(.Directory) then return self~uncertain(rec)
  if answer['dispatchKey'] \== rec['dispatchKey'] | \self~isSafeId(answer['remoteId']) then return self~uncertain(rec)
  rec['remoteId']=answer['remoteId']
  if \self~advance(rec,'SUBMITTED') then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
  return self~reply('SUBMITTED',rec)

::method refresh
  expose journal provider storage
  use strict arg id
  if \self~isSafeId(id) then return self~reply('BAD_JOB_ID')
  if journal==.nil | provider==.nil | storage==.nil then return self~reply('DEPENDENCY_NOT_BOUND')
  rec=journal~read(id)
  if rec==.nil then return self~reply('UNKNOWN_JOB')
  if \self~validRecord(rec,id) then return self~reply('BAD_JOURNAL_RECORD')
  if rec['state'] \== 'SUBMITTED' & rec['state'] \== 'RUNNING' & rec['state'] \== 'CANCEL_REQUESTED' then return self~reply(rec['state'],rec)
  obs=provider~poll(rec['remoteId'])
  if \obs~isA(.Directory) then return self~reply('UNTRUSTED_PROVIDER_EVIDENCE')
  if obs['remoteId'] \== rec['remoteId'] then return self~reply('UNTRUSTED_PROVIDER_EVIDENCE')
  st=obs['state']
  if st=='RUNNING' | st=='SUBMITTED' then do
    if rec['state']=='CANCEL_REQUESTED' then return self~reply('CANCEL_REQUESTED',rec)
    if \self~advance(rec,st) then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
    return self~reply(st,rec)
  end
  if st=='SUCCEEDED' then do
    digest=obs['outputDigest']; sz=obs['outputSize']
    if \self~isDigest(digest) then return self~reply('UNTRUSTED_PROVIDER_EVIDENCE')
    if \datatype(sz,'W') | sz<0 then return self~reply('UNTRUSTED_PROVIDER_EVIDENCE')
    if \self~advance(rec,'COMMITTING') then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
    /* Only an explicit, linked Storage Fabric receipt warrants success.
       COMMITTING is deliberately not auto-retried after a crash. */
    receipt=storage~outputCommit(rec['outputRef'],digest,sz,rec['dispatchKey'])
    if \receipt~isA(.Directory) then return self~reply('COMMITTING',rec)
    if receipt['outcome'] \== 'COMMITTED' | receipt['dispatchKey'] \== rec['dispatchKey'] then return self~reply('COMMITTING',rec)
    if \self~advance(rec,'SUCCEEDED') then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
    return self~reply('SUCCEEDED',rec)
  end
  if st=='FAILED' | st=='CANCELLED' | st=='LOST' then do
    if \self~advance(rec,st) then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
    return self~reply(st,rec)
  end
  return self~reply('UNTRUSTED_PROVIDER_EVIDENCE')

::method cancel
  expose journal provider
  use strict arg id
  if \self~isSafeId(id) then return self~reply('BAD_JOB_ID')
  if journal==.nil | provider==.nil then return self~reply('DEPENDENCY_NOT_BOUND')
  rec=journal~read(id)
  if rec==.nil then return self~reply('UNKNOWN_JOB')
  if \self~validRecord(rec,id) then return self~reply('BAD_JOURNAL_RECORD')
  if rec['state']=='SUCCEEDED' | rec['state']=='FAILED' | rec['state']=='CANCELLED' | rec['state']=='LOST' then return self~reply(rec['state'],rec)
  if rec['state']=='SUBMITTING' | rec['state']=='UNCERTAIN' then return self~reply('UNCERTAIN',rec)
  if rec['state']=='COMMITTING' then return self~reply('COMMITTING',rec)
  if rec['remoteId']=='' then do
    if \self~advance(rec,'CANCELLED') then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
    return self~reply('CANCELLED',rec)
  end
  if rec['state']=='CANCEL_REQUESTED' then return self~reply('CANCEL_REQUESTED',rec)
  if \self~advance(rec,'CANCEL_REQUESTED') then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
  /* A missing cancel ACK is not confirmation of a cancelled job. */
  ignore=provider~cancel(rec['remoteId'])
  return self~reply('CANCEL_REQUESTED',rec)

::method validRecord private
  use strict arg rec, id
  if \rec~isA(.Directory) then return .false
  if rec['jobId']\==id then return .false
  if \self~isDigest(rec['fingerprint']) then return .false
  if \self~isDigest(rec['dispatchKey']) then return .false
  if \datatype(rec['revision'],'W') then return .false
  if rec['revision']<0 then return .false
  if rec['state']==.nil then return .false
  allowed='ACCEPTED SUBMITTING SUBMITTED RUNNING UNCERTAIN CANCEL_REQUESTED COMMITTING HELD SUCCEEDED FAILED CANCELLED LOST'
  if wordpos(rec['state'],allowed)==0 then return .false
  if rec['state']=='SUBMITTED' | rec['state']=='RUNNING' | rec['state']=='CANCEL_REQUESTED' then do
    if \self~isSafeId(rec['remoteId']) then return .false
  end
  return .true

::method advance private
  expose journal
  use strict arg rec, state
  expected=rec['revision']
  next=rec~copy; next['state']=state; next['revision']=expected+1
  if journal~compareAndWrite(rec['jobId'],expected,next) \== 'DURABLE' then return .false
  rec['state']=state; rec['revision']=expected+1
  return .true

::method uncertain private
  use strict arg rec
  if \self~advance(rec,'UNCERTAIN') then return self~reply('JOURNAL_CONFLICT_OR_UNAVAILABLE')
  return self~reply('UNCERTAIN',rec)

::method reply private
  use strict arg outcome, rec=.nil
  d=.Directory~new; d['outcome']=outcome
  d['schema']='compute.remote.controller.reply/0.1'
  if rec\==.nil then do
    d['jobId']=rec['jobId']; d['state']=rec['state']; d['revision']=rec['revision']
  end
  return d

::method isDigest private
  use strict arg value
  if \value~isA(.String) then return .false
  if value~length\==64 then return .false
  return value~verify('0123456789abcdef')==0

::method isSafeId private
  use strict arg value
  if \value~isA(.String) then return .false
  if value~length<1 | value~length>128 then return .false
  return value~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-')==0

::method validate private
  use strict arg fields
  if \fields~isA(.Directory) then return 'BAD_INTENT'
  required='jobId backend workload inputRef outputRef lease entitlement'
  do i=1 to words(required)
    if \fields~hasIndex(word(required,i)) then return 'MISSING_FIELDS'
  end
  if \self~isSafeId(fields['jobId']) then return 'BAD_JOB_ID'
  select
    when fields['backend']=='colab' then do
      w=fields['workload']
      if \w~isA(.Directory) then return 'BAD_WORKLOAD'
      if w['resource']\=='CPU' & w['resource']\=='GPU' & w['resource']\=='TPU' then return 'COLAB_RESOURCE_REQUIRED'
      if (w['resource']=='GPU' | w['resource']=='TPU') & (w['accelerator']==.nil | w['accelerator']=='') then return 'COLAB_ACCELERATOR_REQUIRED'
      if w['resource']=='CPU' & w['accelerator']\==.nil then return 'CPU_WITH_ACCELERATOR'
    end
    when fields['backend']=='zerogpu' then do
      w=fields['workload']
      if \w~isA(.Directory) then return 'BAD_WORKLOAD'
      if w['space']==.nil | w['operation']==.nil then return 'ZEROGPU_OPERATION_REQUIRED'
      if w['space']~isA(.String) then do
        if pos('/',w['space'])==0 | pos('..',w['space'])>0 then return 'ZEROGPU_OPERATION_REQUIRED'
      end
      else return 'ZEROGPU_OPERATION_REQUIRED'
      if w['exclusiveGpu']==.true then return 'ZEROGPU_EXCLUSIVE_GPU_UNSUPPORTED'
    end
    when fields['backend']=='windows_vm' then do
      w=fields['workload']
      if \w~isA(.Directory) then return 'BAD_WORKLOAD'
      if w['imageRef']==.nil | w['imageRef']=='' then return 'WINDOWS_IMAGE_REQUIRED'
    end
    when fields['backend']=='windows_container' then do
      w=fields['workload']
      if \w~isA(.Directory) then return 'BAD_WORKLOAD'
      if w['hostOS']\=='windows' | w['isolation']\=='windows' | w['imageDigest']==.nil then return 'WINDOWS_HOST_AND_IMAGE_REQUIRED'
      if \w['imageDigest']~isA(.String) then return 'WINDOWS_HOST_AND_IMAGE_REQUIRED'
      if w['imageDigest']~left(7)\=='sha256:' | \self~isDigest(w['imageDigest']~substr(8)) then return 'WINDOWS_HOST_AND_IMAGE_REQUIRED'
    end
    otherwise return 'UNSUPPORTED_BACKEND'
  end
  if \fields['inputRef']~isA(.String) | \fields['outputRef']~isA(.String) then return 'BAD_STORAGE_REF'
  if fields['inputRef']=='' | fields['outputRef']=='' then return 'BAD_STORAGE_REF'
  if \fields['lease']~isA(.Directory) | \fields['entitlement']~isA(.Directory) then return 'BAD_AUTHORITY_RECEIPT'
  return 'OK'
