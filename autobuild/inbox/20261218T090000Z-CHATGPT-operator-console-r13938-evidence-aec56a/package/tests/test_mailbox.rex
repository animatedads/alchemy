/* Native ooRexx policy regression. Nothing sent to real Rasen Falcon. */
t=.FakeRFTransport~new
m=.RFOperatorMailbox~new(t)
call chk m~principal='TEST_HUMAN','human principal'
r=m~refresh;call chk r~ok,'refresh'
r=m~choose('REQ-100');call chk r~ok,'select'
r=m~commitDecision('REQ-100',1,'CONFIRM','Proceed');call chk \r~ok,'commit without prepare denied'
r=m~prepareDecision('REQ-100',1,'CONFIRM','Proceed');call chk r~ok,'prepare'
r=m~commitDecision('REQ-100',1,'DECLINE','Proceed');call chk \r~ok & r~code='PREPARED_INTENT_MISMATCH','changed action forbidden'
call chk t~posts=0,'no unauthorized write'
r=m~choose('REQ-100');call chk r~ok,'reselect'
r=m~prepareDecision('REQ-100',1,'CONFIRM','Proceed');call chk r~ok,'prepare confirmation'
r=m~commitDecision('REQ-100',1,'CONFIRM','Proceed');call chk r~ok,'confirm'
call chk t~posts=1 & t~lastType='APPROVAL','exactly one confirmation'
r=m~commitDecision('REQ-100',1,'CONFIRM','Proceed');call chk \r~ok,'replay denied'
r=m~choose('REQ-200');call chk r~ok,'select enquiry'
r=m~prepareDecision('REQ-200',1,'CONFIRM','no');call chk \r~ok,'enquiry cannot confirm'
r=m~prepareDecision('REQ-200',1,'REPLY','Clarified');call chk r~ok,'prepare reply'
r=m~cancelDecision;call chk r~ok,'cancel'
r=m~commitDecision('REQ-200',1,'REPLY','Clarified');call chk \r~ok,'cancelled reply denied'
r=m~prepareDecision('REQ-200',1,'REPLY','Clarified');call chk r~ok,'prepare reply again'
r=m~commitDecision('REQ-200',1,'REPLY','Clarified');call chk r~ok,'reply posted'
call chk t~posts=2,'two writes total'
r=m~choose('REQ-100');call chk r~ok,'choose stale'
r=m~prepareDecision('REQ-100',1,'CONFIRM','Later');call chk r~ok,'prepare stale test'
r=m~refresh;call chk r~ok,'refresh invalidates prepared'
r=m~commitDecision('REQ-100',1,'CONFIRM','Later');call chk \r~ok,'stale commit denied'
call chk t~posts=2,'no ghost posts'
say 'PASS: RFOperatorMailbox native tests'
exit 0
::routine chk
  use arg condition,description
  if \condition then do
    say 'FAIL:' description
    exit 1
  end
::class FakeRFTransport public
::attribute posts get
::attribute lastType get
::method init
  expose posts lastType
  posts=0;lastType=''
::method principal
  return 'TEST_HUMAN'
::method requestsList
  a=.array~new
  x=.directory~new;x['requestId']='REQ-100';x['senderId']='CLAUDE';x['requestType']='JOB_CONFIRMATION';x['subject']='Run job';x['answeredByCaller']=0
  a~append(x)
  y=.directory~new;y['requestId']='REQ-200';y['senderId']='CLAUDE';y['requestType']='ENQUIRY';y['subject']='Question';y['answeredByCaller']=0
  a~append(y)
  return .RFOperatorResult~success(a)
::method requestReply
  expose posts lastType
  use arg requestId,body,requestType
  posts+=1;lastType=requestType
  return .RFOperatorResult~success('REQ-SENT')
::method markRead
  return .RFOperatorResult~success('RCP-1')
::requires '../src/RFOperatorMailbox.cls'
