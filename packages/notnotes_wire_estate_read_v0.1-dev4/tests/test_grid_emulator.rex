/* Wire read-only consumer -> real Grid emulator -> NotNotesGridServiceHost
 * -> bounded read facade -> detached projection. This deliberately uses a
 * fixed, non-deployable host/session fixture: transport qualification only. */
grid = .Grid~new('./wire-grid.events','foreign.openssl.crypto',1)
grid~addMu('LON','uk-london')
grid~addMu('MAN','uk-manchester')
grid~addMu('NYC','us-newyork')
grid~addMi('MI-NOTES','LON')
grid~addClient('WIRE-UK','MAN')
grid~addClient('WIRE-US','NYC')
grid~link('MAN','LON')
grid~link('NYC','LON')
grid~publish('NOTNOTES.READ','MI-NOTES',7)
/* Grid dev17 resolves service locally per MU. A publish on LON must travel
 * to MAN before the browser client can discover it; global resolve alone
 * would conceal an unadvertised named service. */
grid~tick
call check grid~resolve('NOTNOTES.READ','WIRE-UK') == 'MI-NOTES','named service visible at client MU'
call check grid~resolve('NOTNOTES.READ') == 'MI-NOTES','resolved named UK MI service'
credentials = .Table~new
credentials['WIRE-UK'] = 'fixed-uk-session'
credentials['WIRE-US'] = 'fixed-us-session'
service = .WireModelServiceFixture~new
host = .NotNotesGridServiceHost~new(grid,'MI-NOTES',service,credentials)
client = .GridWireReadClientFixture~new(grid,host,'WIRE-UK')
port = .NotNotesWireEstateReadPort~new(client)
call check port~page(0,2),'Grid UK->UK bounded page admitted'
snap = port~snapshot
call check snap['rows']~items == 2,'Grid-backed bounded page rows'
call check snap['rows'][1]['identity'] == 'MININOTES/DOC/STABLE1','Grid stable document identity retained'
call check port~choose('PR-1001','MININOTES/DOC/STABLE1'),'Grid-backed identity read'
call check port~snapshot['detail']['title'] == 'Requested supplies','Grid-backed detail projection'
call check service~calls == 2,'two host-side authorised read actions only'
call check port~invalidate,'host clears protected view on transport disconnect'
call check port~snapshot['state'] == 'DISCONNECTED','emulator client drops cached view after disconnect'
client = .GridWireReadClientFixture~new(grid,host,'WIRE-US')
usPort = .NotNotesWireEstateReadPort~new(client)
call check \usPort~page(0,2),'US Grid route refused'
call check usPort~snapshot['rows']~items == 0,'denied US never gets a retained document'
call check service~calls == 2,'foreign origin never invokes service'
grid~stop
say 'NOTNOTES_WIRE_GRID_EMULATOR_PASS'
exit 0

check: procedure
  use strict arg truth,label
  if \truth then raise syntax 88.900 array('FAIL ' || label)
  say 'PASS ' || label
  return

::class GridWireReadClientFixture
::method init
  expose grid host source serial
  use strict arg grid,host,source
  serial=0
::method list
  use strict arg start,count
  detail=.Directory~new
  detail['start']=start; detail['count']=count
  return self~roundTrip('list',detail)
::method read
  use strict arg key
  detail=.Directory~new
  detail['key']=key
  return self~roundTrip('read',detail)
::method roundTrip private
  expose grid host source serial
  use strict arg action, detail
  serial=serial+1
  msg=.Directory~new
  msg['type']='NOTNOTES.CALL'
  msg['schema']='notnotes.request/1'
  msg['requestId']=source||'-'||serial
  msg['label']='UK-RESIDENT'
  msg['action']=action
  msg['detail']=detail
  if \grid~send(source,'NOTNOTES.READ',msg) then return .nil
  grid~tick
  answer=host~poll
  if answer == .nil then return .nil
  grid~tick
  returned=grid~recv(source)
  if returned == .nil then return .nil
  reply=.Directory~new
  reply['ok']=returned['ok']
  if returned~hasIndex('value') then reply['value']=returned['value']
  return reply

::class WireModelServiceFixture
::attribute calls get
::method init
  expose calls
  calls=0
::method session
  expose calls
  use strict arg trustedIdentity,domain
  return .WireModelIngressFixture~new(self,trustedIdentity)
::method record
  expose calls
  calls=calls+1

::class WireModelIngressFixture
::method init
  expose owner identity
  use strict arg owner,identity
::method invoke
  expose owner identity
  use strict arg action,detail
  if identity \== 'fixed-uk-session' then return .WireModelDecision~new(.false,'METHOD_DENIED')
  if action \== 'read' & action \== 'list' then return .WireModelDecision~new(.false,'UNKNOWN_ACTION')
  owner~record
  if action == 'read' then do
    value=.Directory~new
    value['KEY']=detail['key']
    value['IDENTITY']='MININOTES/DOC/STABLE1'
    value['FORM']='Purchase Request'
    value['TITLE']='Requested supplies'
    value['STATUS']='PENDING APPROVAL'
    return .WireModelDecision~new(.true,'OK',value)
  end
  rows=.Array~new
  do index = 1 to 2
    row=.Directory~new
    row['KEY']='PR-100'||index
    row['IDENTITY']='MININOTES/DOC/STABLE'||index
    row['REVISION']=index
    row['FORM']='Purchase Request'
    row['TITLE']='Requested supplies'
    row['STATUS']='PENDING APPROVAL'
    rows~append(row)
  end
  value=.Directory~new
  value['CONTRACT']='MININOTES.SEMANTIC_COLLECTION/1'
  value['ROWS']=rows
  value['TOTAL']=2
  return .WireModelDecision~new(.true,'OK',value)

::class WireModelDecision
::attribute ok get
::attribute code get
::attribute value get
::method init
  expose ok code value
  use strict arg accepted,reason,payload=.nil
  ok=accepted; code=reason; value=payload

::requires 'NotNotesWireEstateReadPort.cls'
::requires 'NotNotesGridServiceHost.cls'
::requires 'GridEmulator.cls'
