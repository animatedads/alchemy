/* Verify the current Job-to-Node adapter uses live effective Storage evidence. */
numeric digits 30
book=.StorageZoneBook~new
ref=.StorageRef~new("fixture","sha256:"||copies("a",64))
book~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,"GB","fixture"))
expiry=.DateTime~new~ticks+3600
book~putEndpoint(.StorageZoneEndpoint~new("NODE:uk","GB","fixture",expiry))
book~putEndpoint(.StorageZoneEndpoint~new("NODE:expired","GB","fixture",1))
adapter=.JobNodeStorageZoneAdapter~new(book)
call check adapter~constraintFor(ref)<>.nil,"current object constraint"
call check adapter~countriesFor(.array~of("NODE:uk"))[1]=="GB","current node footprint"
call check book~routeExpiryMillis(.array~of("NODE:uk"))=expiry*1000,"attestation bounds allocator milliseconds"
call expectDenied adapter,"NODE:expired"
book~suspend
call check book~policy(ref)==.nil,"suspended policy hidden"
call expectDenied adapter,"NODE:uk"
call check book~routeExpiryMillis(.array~of("NODE:uk"))=0,"suspended route expiry denies"
book~resume
call check adapter~countriesFor(.array~of("NODE:uk"))[1]=="GB","committed route visible"
book~removeEndpoint("NODE:uk")
call expectDenied adapter,"NODE:uk"
say "PASS actual Job-to-Node zoning adapter compatibility"
exit 0
check: procedure
  use strict arg yes,label
  if \yes then raise syntax 88.900 array("FAIL "label)
  say "PASS" label
  return
expectDenied: procedure
  use strict arg adapter,id
  signal on syntax name caught
  x=adapter~countriesFor(.array~of(id))
  signal off syntax
  raise syntax 88.900 array("FAIL endpoint not denied "id)
caught:
  say "PASS rejected endpoint" id
  return
::requires "StorageFabric.cls"
::requires "JobNodeStorageZoneAdapter.cls"
