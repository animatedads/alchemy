/* Native ooRexx protected-projection contract, exact accepted read model. */
client = .ReadClientFixture~new
port = .NotNotesWireEstateReadPort~new(client)
call check port~snapshot['state'] == 'DISCONNECTED','cold session does not show documents'
call check port~page(0,2),'bounded list accepted'
snap = port~snapshot
call check snap['rows']~items == 2,'two rows delivered'
call check snap['rows'][1]['identity'] == 'MININOTES/DOC/STABLE1','real identity retained'
call check \snap['rows'][1]~hasIndex('amount'),'no protected field in row'
call check port~choose('PR-1001','MININOTES/DOC/STABLE1'),'select uses stable key and id'
snap = port~snapshot
call check snap['selectedKey'] == 'PR-1001','selected key supplied by trusted read'
call check snap['detail']['title'] == 'Requested supplies','detail reflects authorised read'
call check \snap['detail']~hasIndex('amount'),'detail strips unapproved business fields'
call check snap['viewRevision'] == 2,'revision increments after accepted actions'
snap['detail']['title'] = 'ATTACK'
call check port~snapshot['detail']['title'] == 'Requested supplies','snapshot mutation detached'
client~mismatch(.true)
call check \port~choose('PR-1001','MININOTES/DOC/STABLE1'),'read identity mismatch refused'
snap = port~snapshot
call check snap['rows']~items == 0 & snap['detail'] == .nil,'identity drift clears protected view'
client~mismatch(.false)
call check port~page(0,100),'100-page upper bound accepted'
call check \port~page(0,101),'101 refused'
call check port~snapshot['rows']~items == 0,'invalid range clears data'
call check port~page(0,2),'reload'
client~deny(.true)
call check \port~page(0,2),'session revocation denies new list'
snap = port~snapshot
call check snap['rows']~items == 0 & snap['detail'] == .nil,'revocation forgets sensitive state'
client~deny(.false)
call check port~page(0,2),'re-authenticated new page'
denialReply = port~perform('NOTNOTES.APPROVE')
call check \denialReply['ok'] & denialReply['status'] == 'ACTION_DENIED','mutation impossible'
call check client~writeCalls == 0,'no write invocation to service'
selection = .Directory~new; selection['key']='PR-1002'; selection['identity']='MININOTES/DOC/STABLE2'
reply = port~perform('NOTNOTES.SELECT_DOCUMENT',selection)
call check reply['ok'],'semantic selection admitted'
call check port~snapshot['selectedKey'] == 'PR-1002','selected second stable id'
wrong = .Directory~new; wrong['key']='PR-1001'; wrong['identity']='MININOTES/DOC/STABLE2'
wrongAnswer=port~perform('NOTNOTES.SELECT_DOCUMENT',wrong)
call check \wrongAnswer['ok'],'same ordinal with wrong identity cannot select'
call check port~snapshot['detail'] == .nil,'wrong identity hides detail'
call check client~reads == 3,'client only asked to read on genuine matches'
call check port~invalidate,'host disconnect invalidates session state'
snap = port~snapshot
call check snap['state'] == 'DISCONNECTED','transport teardown resets view authority'
call check snap['rows']~items == 0 & snap['detail'] == .nil,'disconnect discards all protected projections'
call check snap['selectedKey'] == '','disconnect cannot retain selected identity'
call check port~page(0,2),'new session read may refresh via trusted client'
say 'NOTNOTES_WIRE_ESTATE_PORT_NATIVE_PASS'
exit 0
check: procedure
  use strict arg condition, label
  if \condition then raise syntax 88.900 array('FAIL ' || label)
  say 'PASS ' || label
  return
::class ReadClientFixture
::attribute writeCalls get
::attribute reads get
::method init
  expose denied changed writeCalls reads
  denied=.false; changed=.false; writeCalls=0; reads=0
::method deny
  expose denied
  use strict arg v
  denied=v
::method mismatch
  expose changed
  use strict arg v
  changed=v
::method list
  expose denied
  use strict arg start,count
  out=.Directory~new; out['ok']=\denied
  if denied then return out
  value=.Directory~new
  value['CONTRACT']='MININOTES.SEMANTIC_COLLECTION/1'
  value['TOTAL']=2
  rows=.Array~new
  do key over .Array~of('PR-1001','PR-1002')
    row=.Directory~new
    row['KEY']=key
    if key=='PR-1001' then row['IDENTITY']='MININOTES/DOC/STABLE1'
    else row['IDENTITY']='MININOTES/DOC/STABLE2'
    row['REVISION']=3
    row['TITLE']='Requested supplies'
    row['STATUS']='PENDING APPROVAL'
    row['FORM']='Purchase Request'
    row['amount']='SECRET'
    if rows~items<count then rows~append(row)
  end
  value['ROWS']=rows
  out['value']=value
  return out
::method read
  expose denied changed reads
  use strict arg key
  reads=reads+1
  out=.Directory~new; out['ok']=\denied
  if denied then return out
  value=.Directory~new
  value['KEY']=key
  if changed then value['IDENTITY']='MININOTES/DOC/CHANGED'
  else if key=='PR-1001' then value['IDENTITY']='MININOTES/DOC/STABLE1'
  else value['IDENTITY']='MININOTES/DOC/STABLE2'
  value['FORM']='Purchase Request'; value['TITLE']='Requested supplies'
  value['STATUS']='PENDING APPROVAL'; value['amount']='SECRET'
  out['value']=value
  return out
::requires 'NotNotesWireEstateReadPort.cls'
