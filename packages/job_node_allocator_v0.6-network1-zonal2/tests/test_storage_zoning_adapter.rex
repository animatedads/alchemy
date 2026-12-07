/* Run only with the actual StorageZoning.cls candidate dependency. */
numeric digits 30
book=.StorageZoneBook~new
bridge=.JobNodeStorageZoneAdapter~new(book)
dataDigest=copies("a",64)
ref=.TestRef~new("OBJECT-1",dataDigest)
ignore=book~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,"GB DE","authority-proof"))
c=bridge~constraintFor(ref)
call check c~allowedZones~items=2 & c~allowedZones~hasIndex("GB") & c~allowedZones~hasIndex("DE"),"explicit Storage allowed country set"
ignore=book~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,"GLOBAL","global-authority-proof"))
c=bridge~constraintFor(ref)
call check c~allowedZones~items=words(.StorageZoneCountries~known),"explicit GLOBAL expands to known countries only"
ignore=book~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,"GB","authority-proof"))
ignore=book~putEndpoint(.StorageZoneEndpoint~new("NODE:GB-A","GB","host-proof"))
ignore=book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:BACKUP","GB US","backup-proof"))
countries=bridge~countriesFor(.array~of("NODE:GB-A","PROVIDER:BACKUP"))
call check countries~items=2 & countries~hasItem("US"),"all endpoint countries retained"
ignore=book~removeEndpoint("PROVIDER:BACKUP")
call check denied(bridge,.array~of("PROVIDER:BACKUP")),"revoked endpoint fails closed"
call check \bridge~knownCountry("XX"),"unknown country rejected"
say "PASS Storage actual candidate adapter"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  say "PASS" label
  return
denied: procedure
  use strict arg bridge,ids
  signal on syntax name refused
  ignore=bridge~countriesFor(ids)
  return .false
refused:
  return .true
::class TestRef
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId,digest
::requires "JobNodeStorageZoneAdapter.cls"
::requires "StorageZoning.cls"
