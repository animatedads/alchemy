/* Same contract exercises real StorageZoneBook in estate gate and fixture locally. */
n=0; failures=0
h='0'~copies(64)
book=.StorageZoneBook~new
ref=.ReviewRef~new('obj:1',h)
book~putPolicy(.StorageZonePolicy~new('obj:1',h,'GLOBAL','policy:1'))
numeric digits 30
expiry=.DateTime~new~ticks+3600
book~putEndpoint(.StorageZoneEndpoint~new('NODE:GB','GB','ep:gb',expiry))
book~putEndpoint(.StorageZoneEndpoint~new('NODE:US','US','ep:us',expiry))
book~putEndpoint(.StorageZoneEndpoint~new('ROUTE:EU','GB FR','ep:eu',expiry))
book~putEndpoint(.StorageZoneEndpoint~new('NODE:OLD','GB','ep:old',1))
r=.NelsonZoneReview~new(book)
uk=.array~of('NODE:GB'); us=.array~of('NODE:US'); eu=.array~of('NODE:GB','ROUTE:EU')
a=bound('UKEO',h)
call check 'UK consistent',r~review(a,ref,uk,'p:1','SCAN','r:1')=='CONSISTENT_LOCAL'
call check 'US UK only',r~review(a,ref,us,'p:1','SCAN','r:1')=='MARKING_ZONE_CONFLICT'
call check 'relay includes FR',r~review(a,ref,eu,'p:1','SCAN','r:1')=='MARKING_ZONE_CONFLICT'
a=bound('FIVEYEO',h)
call check 'US five eyes',r~review(a,ref,us,'p:1','SCAN','r:1')=='CONSISTENT_LOCAL'
call check 'EU five eyes',r~review(a,ref,eu,'p:1','SCAN','r:1')=='MARKING_ZONE_CONFLICT'
a=bound('FIVEYEO UKEO',h)
call check 'intersection',r~review(a,ref,us,'p:1','SCAN','r:1')=='MARKING_ZONE_CONFLICT'
a=bound('SECRET//NOFORN',h)
call check 'unresolved caveat',r~review(a,ref,uk,'p:1','SCAN','r:1')=='MARKING_REVIEW_REQUIRED'
a=bound('SECRET',h)
call check 'unresolved origin',r~review(a,ref,uk,'p:1','SCAN','r:1')=='MARKING_REVIEW_REQUIRED'
a=bound('Public information',h)
call check 'unmarked consistency only',r~review(a,ref,uk,'p:1','SCAN','r:1')=='CONSISTENT_LOCAL'
call check 'no release',\r~permitted & \a~permitted
call check 'policy revision',r~review(a,ref,uk,'p:2','SCAN','r:1')=='BINDING_MISMATCH'
call check 'operation',r~review(a,ref,uk,'p:1','COPY','r:1')=='BINDING_MISMATCH'
call check 'route revision',r~review(a,ref,uk,'p:1','SCAN','r:2')=='BINDING_MISMATCH'
call check 'object identity',r~review(a,.ReviewRef~new('obj:2',h),uk,'p:1','SCAN','r:1')=='BINDING_MISMATCH'
call check 'digest',r~review(a,.ReviewRef~new('obj:1','1'~copies(64)),uk,'p:1','SCAN','r:1')=='BINDING_MISMATCH'
call check 'empty route',r~review(a,ref,.array~new,'p:1','SCAN','r:1')=='ROUTE_REQUIRED'
call check 'unknown route',r~review(a,ref,.array~of('NODE:unknown'),'p:1','SCAN','r:1')=='STORAGE_ZONE_DENIED'
call check 'expired route',r~review(a,ref,.array~of('NODE:OLD'),'p:1','SCAN','r:1')=='STORAGE_ZONE_DENIED'
call check 'coverage gap',r~review(bound('ff'x,h),ref,uk,'p:1','SCAN','r:1')=='COVERAGE_REVIEW_REQUIRED'
book~putPolicy(.StorageZonePolicy~new('obj:1',h,'GB','policy:2'))
call check 'authority narrower',r~review(bound('FIVEYEO',h),ref,us,'p:1','SCAN','r:1')=='STORAGE_ZONE_DENIED'
book~suspend
call check 'suspended',r~review(a,ref,uk,'p:1','SCAN','r:1')=='STORAGE_ZONE_DENIED'
book~resume
book~quarantine
call check 'quarantined',r~review(a,ref,uk,'p:1','SCAN','r:1')=='STORAGE_ZONE_DENIED'
call check 'no authority',.NelsonZoneReview~new(.nil)~review(a,ref,uk,'p:1','SCAN','r:1')=='AUTHORITY_UNAVAILABLE'
call check 'missing binding',r~review(.nil,ref,uk,'p:1','SCAN','r:1')=='BINDING_REQUIRED'
say n-failures '/' n 'ZONE REVIEW PASS'
exit failures
bound: procedure
  use strict arg data,h
  return .NelsonBoundEvidence~new('BOUND_LOCAL',h,'obj:1','p:1','SCAN','r:1',.FullNelson~new~inspect(data))
check: procedure expose n failures
  use strict arg label,ok
  n+=1
  if \ok then do; failures+=1; say 'FAIL' label; end
  return
::class ReviewRef
::method init
  expose objectId digest
  use strict arg objectId,digest
::attribute objectId get
::attribute digest get
::requires 'NelsonZoneReview.cls'
::requires 'NelsonBinding.cls'
::requires 'FullNelson.cls'
::requires 'StorageZoning.cls'
