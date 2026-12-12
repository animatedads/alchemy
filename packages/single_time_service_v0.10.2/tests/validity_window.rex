num=0
svc=.TimeValidityWindow~new
n=.TimeClockInterval~new(100,105,'controlled-clock','POLICY_AUTHORISED')
call test n~lower=100 & n~upper=105,'constructor bounds'
call test n~sourceId=='controlled-clock' & n~authorityState=='POLICY_AUTHORISED','constructor provenance'
r=svc~assess(90,110,n)
call test r['status']='INSIDE_TIME_WINDOW','entirely valid'
call test r['timeCriterionSatisfied']=.true,'authorised clock sufficient for time check'
call test r['authorisesUse']=.false,'never authorise certificate use'
r=svc~assess(106,120,n)
call test r['status']='DEFINITELY_TOO_EARLY','too early'
r=svc~assess(0,100,n)
call test r['status']='DEFINITELY_EXPIRED','expired exclusive'
r=svc~assess(102,120,n)
call test r['status']='INDETERMINATE','uncertainty crosses notBefore'
r=svc~assess(0,103,n)
call test r['status']='INDETERMINATE','uncertainty crosses notAfter'
other=.TimeClockInterval~new(100,105,'unverified-clock')
r=svc~assess(90,110,other)
call test r['timeCriterionSatisfied']=.false,'unverified evidence cannot pass even the time gate'
point=.TimeClockInterval~new(100,100,'VIRTUAL')
r=svc~assess(100,101,point)
call test r['status']=='INSIDE_TIME_WINDOW','exact lower boundary'
call test r['clockLowerPosix']=100 & r['clockUpperPosix']=100,'exact virtual time'
call test r['clockSourceId']=='VIRTUAL' & r['clockAuthorityState']=='UNVERIFIED','virtual provenance'
call test r['timeCriterionSatisfied']==.false,'virtual clock cannot satisfy authority gate'
call test r['isCertificateValidation']==.false & r['authorisesUse']==.false,'no certificate authority'
r=svc~assess(99,100,point)
call test r['status']=='DEFINITELY_EXPIRED','exact exclusive upper boundary'
call test rejects('INVERTED'),'inverted clock rejected'
call test rejects('AUTHORITY'),'unknown authority rejected'
call test rejects('EMPTY'),'empty validity rejected'
call test rejects('MUTATE'),'read-only attribute cannot be set'
reply=.TimeEndpointReply~new(.true,'payload')
call test reply~ok & reply~result=='payload' & reply~fault==.nil,'endpoint reply compatibility'
say 'PASS validity window checks:' num
exit 0
test:
  parse arg works, explanation
  if \works then do
    say 'FAIL:' explanation
    exit 1
  end
  num=num+1
  return

rejects: procedure
  use strict arg which
  signal on syntax name rejected
  select
    when which=='INVERTED' then c=.TimeClockInterval~new(2,1,'HOST')
    when which=='AUTHORITY' then c=.TimeClockInterval~new(1,2,'HOST','UNKNOWN')
    when which=='EMPTY' then r=.TimeValidityWindow~new~assess(1,1,.TimeClockInterval~new(1,1,'HOST'))
    when which=='MUTATE' then do
      c=.TimeClockInterval~new(1,2,'HOST')
      c~lower=0
    end
    otherwise return .false
  end
  return .false
rejected:
  if which=='MUTATE' then return condition('O')~code=97.1
  return condition('O')~code=93.900

::requires 'TimeValidityWindow.cls'
::requires 'TimeServiceEndpoint.cls'
