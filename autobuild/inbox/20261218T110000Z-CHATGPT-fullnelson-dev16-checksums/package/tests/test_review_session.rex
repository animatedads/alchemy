/* Synthetic resident review lifecycle checks. Also run with actual StorageZoning. */
n=0; failures=0
numeric digits 30
h='0'~copies(64)
ref=.SessionRef~new('obj:1',h)
book=.StorageZoneBook~new
expiry=.DateTime~new~ticks+3600
book~putPolicy(.StorageZonePolicy~new('obj:1',h,'GLOBAL','p:1'))
book~putEndpoint(.StorageZoneEndpoint~new('NODE:GB','GB','ep:gb',expiry))
book~putEndpoint(.StorageZoneEndpoint~new('NODE:GB2','GB','ep:gb2',expiry))
book~putEndpoint(.StorageZoneEndpoint~new('NODE:US','US','ep:us',expiry))
uk=.array~of('NODE:GB'); uk2=.array~of('NODE:GB2'); us=.array~of('NODE:US')
b=.NelsonBoundEvidence~new('BOUND_LOCAL',h,'obj:1','p:1','SCAN','r:1',.FullNelson~new~inspect('UKEO'))
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
call check 'initial',s~recheck(ref,uk,'p:1','SCAN','r:1')=='CONSISTENT_LOCAL'
call check 'never permit',\s~permitted
call check 'route change',s~recheck(ref,uk2,'p:1','SCAN','r:1')=='SESSION_RETIRED'
call check 'restore route cannot revive',s~recheck(ref,uk,'p:1','SCAN','r:1')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
book~suspend
call check 'suspended',s~recheck(ref,uk,'p:1','SCAN','r:1')=='SESSION_RETIRED'
book~resume
call check 'restore cannot revive',s~recheck(ref,uk,'p:1','SCAN','r:1')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
call check 'fresh review after restore',s~recheck(ref,uk,'p:1','SCAN','r:1')=='CONSISTENT_LOCAL'
book~putPolicy(.StorageZonePolicy~new('obj:1',h,'GB','p:2'))
call check 'policy update retires',s~recheck(ref,uk,'p:1','SCAN','r:1')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
call check 'revision change',s~recheck(ref,uk,'p:2','SCAN','r:1')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
call check 'operation change',s~recheck(ref,uk,'p:1','COPY','r:1')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
call check 'route revision',s~recheck(ref,uk,'p:1','SCAN','r:2')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
call check 'digest change',s~recheck(.SessionRef~new('obj:1','1'~copies(64)),uk,'p:1','SCAN','r:1')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
call check 'object change',s~recheck(.SessionRef~new('obj:2',h),uk,'p:1','SCAN','r:1')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
call check 'explicit retire',s~retire=='SESSION_RETIRED'
call check 'retired no access',s~recheck(ref,uk,'p:1','SCAN','r:1')=='SESSION_RETIRED' & \s~permitted
s=.NelsonReviewSession~new(book,b,ref,us,'p:1','SCAN','r:1')
call check 'initial conflict',s~recheck(ref,us,'p:1','SCAN','r:1')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(.nil,b,ref,uk,'p:1','SCAN','r:1')
call check 'missing authority',s~recheck(ref,uk,'p:1','SCAN','r:1')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
book~putEndpoint(.StorageZoneEndpoint~new('NODE:GB','GB','ep:expired',1))
call check 'attestation change',s~recheck(ref,uk,'p:1','SCAN','r:1')=='SESSION_RETIRED'
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
call check 'expired initial',s~recheck(ref,uk,'p:1','SCAN','r:1')=='SESSION_RETIRED'
book~putEndpoint(.StorageZoneEndpoint~new('NODE:GB','GB','ep:new',expiry))
s=.NelsonReviewSession~new(book,b,ref,uk,'p:1','SCAN','r:1')
book~quarantine
call check 'quarantine',s~recheck(ref,uk,'p:1','SCAN','r:1')=='SESSION_RETIRED'
call check 'quarantine no permit',\s~permitted
say n-failures '/' n 'REVIEW SESSION PASS'
exit failures
check: procedure expose n failures
  use strict arg label,ok
  n+=1
  if \ok then do; failures+=1; say 'FAIL' label; end
  return
::class SessionRef
::method init
  expose objectId digest
  use strict arg objectId,digest
::attribute objectId get
::attribute digest get
::requires 'NelsonReviewSession.cls'
::requires 'NelsonBinding.cls'
::requires 'FullNelson.cls'
::requires 'StorageZoning.cls'
