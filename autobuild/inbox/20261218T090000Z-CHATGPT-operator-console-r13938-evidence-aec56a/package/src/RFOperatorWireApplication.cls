/* Server-authoritative Wire UI application adapter. Requires actual compiled
   semantic release at deployment; no browser-generated decisions. */
::class RFOperatorWireApplication subclass WireUIApplication public
::attribute mailbox get
::method init
  expose mailbox
  use arg appId,sessionId,accessPointId,view,projection,mailboxArg
  self~init:super(appId,sessionId,accessPointId,view,projection)
  mailbox=mailboxArg
  if mailbox==.nil then raise syntax 88.900 array('Mailbox required')

::method installInitialView
  v=self~view; p=self~projection
  shell=.table~new; shell['title']='Rasen Falcon'; shell['subtitle']='Operator requests and authorisations'; shell['visible']=.true
  call rfMust v~createInstance('root','RF_OPERATOR_SHELL@1',shell)
  summary=.table~new; summary['total']=0; summary['visible']=.true
  call rfMust v~createInstance('summary','RF_OPERATOR_SUMMARY@1',summary,'root')
  inbox=.table~new; inbox['visible']=.true
  call rfMust v~createInstance('inbox','RF_OPERATOR_INBOX@1',inbox,'root')
  detail=.table~new; detail['visible']=.false
  call rfMust v~createInstance('detail','RF_OPERATOR_DETAIL@1',detail,'root')
  p~bindSlots('summary.group','summary'); p~bindSlots('inbox.group','inbox'); p~bindSlots('detail.group','detail')
  return self~reload

::method reload
  r=self~mailbox~refresh; if \r~ok then return .WireUIResult~failure(r~code)
  rows=self~mailbox~rows; x=.table~new; x['total']=rows~items
  /* Invalidate presentation of any prior pending human decision. */
  blank=.table~new; blank['visible']=.false;call rfMust self~mutateState('detail.group',blank)
  call rfMust self~mutateState('summary.group',x)
  /* Stable server-minted request identities; no browser-supplied target ID. */
  do id over rows~allIndexes
    rec=rows[id]; instanceId='request:'||id
    x=.table~new
    x['requestId']=id; x['subject']=rec['subject']; x['senderId']=rec['senderId']; x['requestType']=rec['requestType']; x['occurredAt']=rec['occurredAt']
    x['label']=rec['subject']; x['action']='REQUEST.OPEN'
    if self~view~instance(instanceId)==.nil then call rfMust self~createViewInstance(instanceId,'RF_OPERATOR_REQUEST_ROW@1',x,'inbox')
    self~view~setActionAvailable(instanceId,'REQUEST.OPEN',.true)
  end
  return .WireUIResult~success(self,'INBOX_REFRESHED')

::method dispatchSemanticAction
  use arg action,message
  d=self~detailOf(message)
  select
    when action='INBOX.REFRESH' then return self~reload
    when action='REQUEST.OPEN' then do
      instanceId=self~fieldOf(message,'elementInstance','')
      if instanceId~left(8)<>'request:' then return .WireUIResult~failure('REQUEST_INSTANCE_INVALID')
      /* Row identity resolved from native view state, not a caller-supplied ID. */
      item=self~view~instance(instanceId)
      if item==.nil then return .WireUIResult~failure('REQUEST_INSTANCE_MISSING')
      id=self~fieldOf(item['slots'],'requestId','')
      r=self~mailbox~choose(id); if \r~ok then return .WireUIResult~failure(r~code)
      rec=r~value
      slots=.table~new
      do key over .array~of('requestId','subject','senderId','recipientId','requestType','occurredAt','body','parentRequestId','rootRequestId')
        if rec~hasIndex(key) then slots[key]=rec[key]
      end
      slots['visible']=.true; slots['generation']=self~mailbox~generation
      return self~mutateState('detail.group',slots)
    end
    when action='REQUEST.PREPARE' then do
      rec=self~mailbox~selected
      if rec==.nil then return .WireUIResult~failure('NO_SELECTED_REQUEST')
      kind=self~fieldOf(d,'kind','')
      content=self~fieldOf(d,'body','')
      generation=self~fieldOf(d,'generation',-1)
      gate=self~mailbox~prepareDecision(rec['requestId'],generation,kind,content)
      if \gate~ok then return .WireUIResult~failure(gate~code)
      slots=.table~new;slots['visible']=.true
      slots['confirmationRequired']=.true;slots['pendingKind']=kind
      slots['pendingText']=content;slots['pendingRequestId']=rec['requestId']
      return self~mutateState('detail.group',slots)
    end
    when action='REQUEST.CANCEL' then do
      ignore=self~mailbox~cancelDecision
      slots=.table~new;slots['confirmationRequired']=.false
      return self~mutateState('detail.group',slots)
    end
    when action='REQUEST.COMMIT' then do
      rec=self~mailbox~selected
      if rec==.nil then return .WireUIResult~failure('NO_SELECTED_REQUEST')
      kind=self~fieldOf(d,'kind','')
      content=self~fieldOf(d,'body','')
      generation=self~fieldOf(d,'generation',-1)
      r=self~mailbox~commitDecision(rec['requestId'],generation,kind,content)
      if \r~ok then return .WireUIResult~failure(r~code)
      return self~reload
    end
    when action='REQUEST.MARK_READ' then do
      rec=self~mailbox~selected
      if rec==.nil then return .WireUIResult~failure('NO_SELECTED_REQUEST')
      r=self~mailbox~markRead(rec['requestId'])
      if \r~ok then return .WireUIResult~failure(r~code)
      return .WireUIResult~success(self,'MARKED_READ')
    end
    otherwise return .WireUIResult~failure('UNSUPPORTED_ACTION',action)
  end

::method detailOf private
  use arg message
  if message==.nil then return .directory~new
  if message~hasIndex('detail') then return message['detail']
  return .directory~new
::method fieldOf private
  use arg dictionary,key,default=.nil
  if dictionary<>.nil then if dictionary~hasIndex(key) then return dictionary[key]
  return default

::routine rfMust
  use arg r
  if \r~ok then raise syntax 88.900 array(r~code,r~detail)
  return r
::requires 'WireUIAll.cls'
::requires 'RFOperatorMailbox.cls'
