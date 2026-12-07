/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Bridge to Storage Fabric zoning candidate 4e6d29bfc57f.
 * Trusted composition only; no caller-controlled provider/route claims.
 */
::options digits 30
::class JobNodeStorageZoneAdapter public
::constant module_version "0.6-network1-zonal1"
::method init
  expose book
  use strict arg book
  if \book~isA(.StorageZoneBook) then raise syntax 88.900 array("Authoritative StorageZoneBook required")
::method knownCountry
  use strict arg country
  return wordpos(country,.StorageZoneCountries~known)>0
::method constraintFor
  expose book
  use strict arg ref
  p=book~policy(ref)
  if p==.nil then raise syntax 88.900 array("Storage zone policy missing or changed digest")
  if p~global then countries=.StorageZoneCountries~known
  else countries=.StorageZoneCountries~canonical(p~countries)
  identity="storage:"||p~objectId~c2x||":"||p~digest~c2x||":"||p~evidenceRef~c2x
  return .JobNodeZoneConstraint~new(identity,countries~makeArray(" "))
::method countriesFor
  expose book
  use strict arg endpointIds
  if endpointIds~class\==.array then raise syntax 88.900 array("Explicit endpoint identities required")
  if endpointIds~size\=endpointIds~items | endpointIds~dimension>1 then raise syntax 88.900 array("Dense endpoint list required")
  endpoints=.table~new
  do ep over book~allEndpoints
    endpoints[ep~endpointId]=ep
  end
  set=.directory~new
  do endpointId over endpointIds
    if endpointId~class\==.string then raise syntax 88.900 array("Invalid endpoint identity")
    ep=endpoints[endpointId]
    if ep==.nil then raise syntax 88.900 array("Unknown or revoked endpoint")
    if ep~evidenceRef=="" then raise syntax 88.900 array("Unverified endpoint")
    countries=.StorageZoneCountries~canonical(ep~countries)
    do country over countries~makeArray(" ")
      set[country]=.true
    end
  end
  out=set~allIndexes; out~sort
  return out
::method routeEvidence
  use strict arg request,capability,executionIds,memoryIds,storageIds,transitIds,routeMode,validUntil,proofRef
  if \executionIds~hasItem("NODE:"||capability~nodeId) then raise syntax 88.900 array("Actual execution node endpoint required")
  return .JobNodeZoneRouteEvidence~new(.SHA256~new(request~canonical)~digest~upper,capability~nodeId,capability~generation,self~countriesFor(executionIds),self~countriesFor(memoryIds),self~countriesFor(storageIds),self~countriesFor(transitIds),routeMode,validUntil,proofRef)
::requires "JobNodeZoning.cls"
::requires "StorageZoning.cls"
::requires "crypto.cls"
