/* Run only with the actual StorageZoning.cls candidate dependency. */
numeric digits 30
now=.DateTime~new~ticks
longExpiry=now+600
shortExpiry=now+120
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
ignore=book~putEndpoint(.StorageZoneEndpoint~new("NODE:GB-A","GB","host-proof",longExpiry))
ignore=book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:BACKUP","GB US","backup-proof",longExpiry))
countries=bridge~countriesFor(.array~of("NODE:GB-A","PROVIDER:BACKUP"))
call check countries~items=2 & countries~hasItem("US"),"all endpoint countries retained"
ignore=book~removeEndpoint("PROVIDER:BACKUP")
call check denied(bridge,.array~of("PROVIDER:BACKUP")),"revoked endpoint fails closed"
call check \bridge~knownCountry("XX"),"unknown country rejected"
/* The actual candidate11 StorageZoneBook, not a replacement book. */
ignore=book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:GB","GB","provider-proof",longExpiry))
ignore=book~putEndpoint(.StorageZoneEndpoint~new("WORKSPACE:GB","GB","workspace-proof",longExpiry))
ignore=book~putEndpoint(.StorageZoneEndpoint~new("ROUTE:GB","GB","route-proof",shortExpiry))
execIds=.array~of("NODE:GB-A","PROVIDER:GB","WORKSPACE:GB")
memoryIds=execIds~copy
storageIds=.array~of("PROVIDER:GB")
transitIds=.array~of("ROUTE:GB")
cap=.NodeCapabilityStatement~new("GB-A")
req=.JobPlacementRequest~new("J1",.JobNodeRequirement~new,"OWNER")
gen=bridge~generation
e=bridge~routeEvidence(req,cap,execIds,memoryIds,storageIds,transitIds,"NETWORK",longExpiry*1000,"fixture-proof",gen)
call check e~validUntil=shortExpiry*1000,"earliest actual transit expiry caps route"
e=bridge~routeEvidence(req,cap,execIds,memoryIds,storageIds,transitIds,"NETWORK",(now+60)*1000,"fixture-proof",gen)
call check e~validUntil=(now+60)*1000,"earlier policy or route-attestation validity caps route"
e=bridge~routeEvidence(req,cap,execIds,memoryIds,storageIds,.array~new,"LOCAL_ONLY",longExpiry*1000,"fixture-proof",gen)
call check e~validUntil=longExpiry*1000,"local route omits only empty transit footprint"
call check routeDenied(bridge,req,cap,execIds,.array~new,storageIds,transitIds,gen),"missing memory footprint rejected"
call check routeDenied(bridge,req,cap,execIds,memoryIds,storageIds,.array~new,gen),"missing network transit rejected"
ignore=book~putEndpoint(.StorageZoneEndpoint~new("ROUTE:GB","GB","route-proof",now+90))
call check routeDenied(bridge,req,cap,execIds,memoryIds,storageIds,transitIds,gen),"stale pinned book generation rejected"
gen=bridge~generation
e=bridge~routeEvidence(req,cap,execIds,memoryIds,storageIds,transitIds,"NETWORK",longExpiry*1000,"fixture-proof",gen)
call check e~validUntil=(now+90)*1000,"shorter renewed endpoint validity observed"
ignore=book~putEndpoint(.StorageZoneEndpoint~new("ROUTE:GB","GB","route-proof",0))
call check routeDenied(bridge,req,cap,execIds,memoryIds,storageIds,transitIds,bridge~generation),"undated transit denied"
ignore=book~putEndpoint(.StorageZoneEndpoint~new("ROUTE:GB","GB","route-proof",now-1))
call check routeDenied(bridge,req,cap,execIds,memoryIds,storageIds,transitIds,bridge~generation),"expired transit denied"
ignore=book~putEndpoint(.StorageZoneEndpoint~new("ROUTE:GB","GB","route-proof",longExpiry))
book~suspend
call check routeDenied(bridge,req,cap,execIds,memoryIds,storageIds,transitIds,bridge~generation),"suspended authority denies even registered endpoints"
book~resume
ignore=book~removeEndpoint("ROUTE:GB")
call check routeDenied(bridge,req,cap,execIds,memoryIds,storageIds,transitIds,bridge~generation),"revoked transit denied"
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
routeDenied: procedure
  use strict arg bridge,req,cap,execIds,memoryIds,storageIds,transitIds,gen
  signal on syntax name refusedRoute
  numeric digits 30
  ignore=bridge~routeEvidence(req,cap,execIds,memoryIds,storageIds,transitIds,"NETWORK",(.DateTime~new~ticks+600)*1000,"fixture-proof",gen)
  return .false
refusedRoute:
  return .true
::class TestRef
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId,digest
::requires "JobNodeStorageZoneAdapter.cls"
::requires "StorageZoning.cls"

::requires "JobNodeAllocator.cls"
