/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Bridge to the shared StorageZoneBook used by Memory Fabric candidate11.
 * Review candidate for REQ-00008403; not an accepted release.
 * Trusted composition only; no caller-controlled provider/route claims.
 */
::options digits 30
::class JobNodeStorageZoneAdapter public
::constant module_version "0.6-network1-zonal2"
::method init
  expose book
  use strict arg book
  if \book~isA(.StorageZoneBook) then raise syntax 88.900 array("Authoritative StorageZoneBook required")
::method generation
  expose book
  return book~generation
::method knownCountry
  use strict arg country
  return wordpos(country,.StorageZoneCountries~known)>0
::method constraintFor
  expose book
  use strict arg ref,expectedGeneration=.nil
  generation=book~generation
  if expectedGeneration\==.nil then if expectedGeneration\==generation then raise syntax 88.900 array("Storage zone generation changed")
  p=book~policy(ref)
  if p==.nil then raise syntax 88.900 array("Storage zone policy missing or changed digest")
  if p~global then countries=.StorageZoneCountries~known
  else countries=.StorageZoneCountries~canonical(p~countries)
  identity="storage:"||p~objectId~c2x||":"||p~digest~c2x||":"||p~evidenceRef~c2x
  if book~suspended | book~generation\==generation then raise syntax 88.900 array("Storage zone authority changed")
  return .JobNodeZoneConstraint~new(identity,countries~makeArray(" "))
::method countriesFor
  expose book
  use strict arg endpointIds
  if endpointIds~class\==.array then raise syntax 88.900 array("Explicit endpoint identities required")
  if endpointIds~size\=endpointIds~items | endpointIds~dimension>1 then raise syntax 88.900 array("Dense endpoint list required")
  generation=book~generation
  set=.directory~new
  do endpointId over endpointIds
    if endpointId~class\==.string then raise syntax 88.900 array("Invalid endpoint identity")
    ep=book~endpoint(endpointId)
    if ep==.nil then raise syntax 88.900 array("Unknown, expired or revoked endpoint")
    if ep~evidenceRef=="" then raise syntax 88.900 array("Unverified endpoint")
    countries=.StorageZoneCountries~canonical(ep~countries)
    do country over countries~makeArray(" ")
      set[country]=.true
    end
  end
  if book~suspended | book~generation\==generation then raise syntax 88.900 array("Storage zone authority changed")
  out=set~allIndexes; out~sort
  return out
::method routeEvidence
  expose book
  use strict arg request,capability,executionIds,memoryIds,storageIds,transitIds,routeMode,validUntil,proofRef,expectedGeneration=.nil
  /* Caller is trusted topology authority. Capture one book generation across
   * all footprints; require the generation captured by the trusted resolver
   * before reading its input policies.
   * No raw recorded/journal endpoint can authorize a route. */
  generation=book~generation
  if expectedGeneration==.nil then raise syntax 88.900 array("Storage zone generation pin required")
  if expectedGeneration\==generation then raise syntax 88.900 array("Storage zone generation changed")
  if book~suspended then raise syntax 88.900 array("Storage zone authority suspended")
  if \datatype(validUntil,"W") | validUntil<=0 then raise syntax 88.900 array("Positive policy/route validity required")
  if proofRef~class\==.string | proofRef=="" then raise syntax 88.900 array("Route attestation required")
  unionIds=.table~new
  do ids over .array~of(executionIds,memoryIds,storageIds,transitIds)
    if ids~class\==.array then raise syntax 88.900 array("Explicit endpoint identities required")
    if ids~dimension\=1 | ids~size\=ids~items then raise syntax 88.900 array("Dense endpoint list required")
    do id over ids
      if id~class\==.string then raise syntax 88.900 array("Invalid endpoint identity")
      if id=="" then raise syntax 88.900 array("Invalid endpoint identity")
      unionIds[id]=.true
    end
  end
  if executionIds~items=0 | memoryIds~items=0 | storageIds~items=0 then raise syntax 88.900 array("Complete execution, memory and storage endpoints required")
  if \executionIds~hasItem("NODE:"||capability~nodeId) then raise syntax 88.900 array("Actual execution node endpoint required")
  if routeMode=="NETWORK" & transitIds~items=0 then raise syntax 88.900 array("Network route endpoints required")
  if routeMode=="LOCAL_ONLY" & transitIds~items>0 then raise syntax 88.900 array("Local route cannot have transit endpoints")
  route=unionIds~allIndexes
  expiry=book~routeExpiryMillis(route)
  if \datatype(expiry,"W") | expiry<=0 then raise syntax 88.900 array("Storage route expiry unavailable")
  execution=self~countriesFor(executionIds)
  memory=self~countriesFor(memoryIds)
  storage=self~countriesFor(storageIds)
  transit=self~countriesFor(transitIds)
  /* Re-read live expiry after country resolution; deny if state changed. */
  fresh=book~routeExpiryMillis(route)
  if \datatype(fresh,"W") | fresh<=0 then raise syntax 88.900 array("Storage route expired")
  if book~suspended | book~generation\==generation then raise syntax 88.900 array("Storage zone authority changed")
  bound=min(validUntil,expiry,fresh)
  if bound<=.DateTime~new~ticks*1000 then raise syntax 88.900 array("Storage route validity expired")
  evidence=.JobNodeZoneRouteEvidence~new(.SHA256~new(request~canonical)~digest~upper,capability~nodeId,capability~generation,execution,memory,storage,transit,routeMode,bound,proofRef)
  if book~suspended | book~generation\==generation then raise syntax 88.900 array("Storage zone authority changed")
  if bound<=.DateTime~new~ticks*1000 then raise syntax 88.900 array("Storage route validity expired")
  return evidence
::requires "JobNodeZoning.cls"
::requires "StorageZoning.cls"
::requires "crypto.cls"
