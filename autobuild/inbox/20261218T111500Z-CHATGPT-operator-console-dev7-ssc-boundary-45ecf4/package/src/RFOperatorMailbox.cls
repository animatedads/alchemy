/* RF operator domain. All decisions are append-only mailbox evidence, never jobs. */
::class RFOperatorMailbox public
::attribute transport get
::attribute rows get
::attribute generation get
::attribute selectedId get
::attribute principal get
::attribute pending get

::method init
  expose transport rows generation selectedId principal pending
  use strict arg transport
  if transport==.nil then raise syntax 88.900 array('Authenticated native transport required')
  do methodName over .array~of('REQUESTSLIST','REQUESTREPLY','MARKREAD','PRINCIPAL')
    if \transport~hasMethod(methodName) then raise syntax 88.900 array('Missing transport method',methodName)
  end
  principal=transport~principal~string~strip
  if principal='' | principal~upper='CHATGPT' | principal~upper='ANONYMOUS' then raise syntax 88.900 array('Authenticated human principal required')
  rows=.directory~new; generation=0; selectedId=''; pending=.nil

::method refresh
  expose transport rows generation selectedId pending
  r=transport~requestsList(.false)
  if \r~ok then return r
  incoming=r~value
  if incoming==.nil then return .RFOperatorResult~failure('INVALID_MAILBOX_SNAPSHOT')
  staged=.directory~new
  do item over incoming
    if item==.nil | \item~hasMethod('HASINDEX') then return .RFOperatorResult~failure('INVALID_MAILBOX_RECORD')
    if \item~hasIndex('requestId') then return .RFOperatorResult~failure('MISSING_REQUEST_ID')
    id=item['requestId']~string~strip
    if id='' | staged~hasIndex(id) then return .RFOperatorResult~failure('DUPLICATE_OR_EMPTY_ID',id)
    staged[id]=item
  end
  rows=staged; generation+=1; selectedId='';pending=.nil
  return .RFOperatorResult~success(rows,'REFRESHED')

::method choose
  expose rows selectedId pending
  use strict arg requestId
  requestId=requestId~string~strip
  if \rows~hasIndex(requestId) then return .RFOperatorResult~failure('REQUEST_NOT_IN_SNAPSHOT',requestId)
  selectedId=requestId;pending=.nil
  return .RFOperatorResult~success(rows[requestId],'SELECTED')

::method selected
  expose rows selectedId
  if selectedId='' then return .nil
  if \rows~hasIndex(selectedId) then return .nil
  return rows[selectedId]

::method prepareDecision
  expose rows selectedId generation pending principal
  use strict arg requestId,seenGeneration,kind,body
  kind=kind~string~upper~strip;body=body~string~strip
  pending=.nil
  if kind<>'CONFIRM' & kind<>'DECLINE' & kind<>'REPLY' & kind<>'QUERY' then return .RFOperatorResult~failure('ACTION_NOT_ALLOWED')
  if requestId='' | requestId<>selectedId then return .RFOperatorResult~failure('REQUEST_NOT_SELECTED')
  if seenGeneration<>generation then return .RFOperatorResult~failure('STALE_SELECTION')
  if \rows~hasIndex(requestId) then return .RFOperatorResult~failure('REQUEST_NOT_IN_SNAPSHOT')
  if body='' then return .RFOperatorResult~failure('REASON_REQUIRED')
  if body~length>16000 then return .RFOperatorResult~failure('REPLY_TOO_LONG')
  rec=rows[requestId]
  if kind='CONFIRM' | kind='DECLINE' then do
    if \self~isAuthorisationRequest(rec) then return .RFOperatorResult~failure('NOT_AN_AUTHORISATION_REQUEST')
    if rec~hasIndex('senderId') then if rec['senderId']~string~upper=principal~upper then return .RFOperatorResult~failure('SELF_APPROVAL_FORBIDDEN')
    if rec~hasIndex('answeredByCaller') then if rec['answeredByCaller']~string='1' then return .RFOperatorResult~failure('ALREADY_ANSWERED')
  end
  intent=.directory~new
  intent['requestId']=requestId;intent['generation']=generation;intent['kind']=kind;intent['body']=body
  pending=intent
  return .RFOperatorResult~success(rec,'AWAITING_EXPLICIT_CONFIRMATION')

::method cancelDecision
  expose pending
  pending=.nil
  return .RFOperatorResult~success(.nil,'CANCELLED')

::method commitDecision
  expose transport rows generation selectedId pending
  use strict arg requestId,seenGeneration,kind,body
  if pending==.nil then return .RFOperatorResult~failure('EXPLICIT_PREPARATION_REQUIRED')
  intent=pending
  pending=.nil /* Single use, including transport errors */
  kind=kind~string~upper~strip;body=body~string~strip
  if requestId<>intent['requestId'] | seenGeneration<>intent['generation'] | kind<>intent['kind'] | body<>intent['body'] then return .RFOperatorResult~failure('PREPARED_INTENT_MISMATCH')
  if seenGeneration<>generation | selectedId<>requestId then return .RFOperatorResult~failure('STALE_SELECTION')
  if \rows~hasIndex(requestId) then return .RFOperatorResult~failure('REQUEST_NOT_IN_SNAPSHOT')
  rec=rows[requestId]
  if kind='CONFIRM' | kind='DECLINE' then do
    if \self~isAuthorisationRequest(rec) then return .RFOperatorResult~failure('NOT_AN_AUTHORISATION_REQUEST')
    if rec~hasIndex('answeredByCaller') then if rec['answeredByCaller']~string='1' then return .RFOperatorResult~failure('ALREADY_ANSWERED')
  end
  /* Avoid guessing whether transport failure occurred before or after remote commit.
     A new snapshot and fresh human review are always required before retry. */
  selectedId=''
  if kind='CONFIRM' then do;requestType='APPROVAL';prefix='CONFIRMED by operator after review: ';end
  else if kind='DECLINE' then do;requestType='DECLINED';prefix='DECLINED by operator after review: ';end
  else if kind='QUERY' then do;requestType='QUESTION';prefix='';end
  else do;requestType='REPLY';prefix='';end
  r=transport~requestReply(requestId,prefix||body,requestType)
  if \r~ok then return r
  return .RFOperatorResult~success(r~value,'REPLY_POSTED_REFRESH_REQUIRED')

::method isAuthorisationRequest
  use strict arg record
  if \record~hasIndex('requestType') then return .false
  typ=record['requestType']~string~upper
  return typ='AUTHORISATION' | typ='AUTHORIZATION' | typ='APPROVAL_REQUEST' | typ='JOB_CONFIRMATION'

::method markRead
  expose transport rows
  use strict arg requestId
  if \rows~hasIndex(requestId) then return .RFOperatorResult~failure('REQUEST_NOT_IN_SNAPSHOT')
  return transport~markRead(requestId)

::class RFOperatorResult public
::attribute ok get
::attribute code get
::attribute value get
::method init
  expose ok code value
  use arg okArg,codeArg,valueArg=.nil
  ok=okArg;code=codeArg;value=valueArg
::method success class
  use arg value=.nil,code='OK'
  return self~new(.true,code,value)
::method failure class
  use arg code,value=.nil
  return self~new(.false,code,value)
