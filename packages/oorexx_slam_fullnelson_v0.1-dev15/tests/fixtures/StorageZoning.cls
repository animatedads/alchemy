/* Local contract fixture ONLY, not the estate implementation. */
::options digits 30
::class StorageZoneDecision public
::method init
  expose allowed
  use strict arg allowed
::attribute allowed get
::class StorageZonePolicy public
::method init
  expose objectId digest countries evidenceRef
  use strict arg objectId,digest,countries,evidenceRef
::attribute objectId get
::attribute digest get
::attribute countries get
::method permits
  expose countries
  use strict arg values
  if countries=='GLOBAL' then return .true
  do country over values~space~makeArray(' ')
    if wordpos(country,countries)=0 then return .false
  end
  return .true
::class StorageZoneEndpoint public
::method init
  expose endpointId countries evidenceRef expiry
  use strict arg endpointId,countries,evidenceRef,expiry
::attribute endpointId get
::attribute countries get
::method expired
  expose expiry
  return expiry<=.DateTime~new~ticks
::class StorageZoneBook public
::method init
  expose policies endpoints generation suspended
  policies=.table~new; endpoints=.table~new; generation=0; suspended=.false
::attribute generation get
::method putPolicy
  expose policies generation
  use strict arg policy
  policies[policy~objectId]=policy; generation+=1
::method putEndpoint
  expose endpoints generation
  use strict arg ep
  endpoints[ep~endpointId]=ep; generation+=1
::method suspend
  expose suspended generation
  suspended=.true; generation+=1
::method resume
  expose suspended generation
  suspended=.false; generation+=1
::method quarantine
  expose policies endpoints generation
  policies~empty; endpoints~empty; generation+=1
::method endpoint
  expose endpoints suspended
  use strict arg id
  if suspended then return .nil
  ep=endpoints[id]
  if ep==.nil then return .nil
  if ep~expired then return .nil
  return ep
::method check
  expose policies suspended
  use strict arg ref,route
  p=policies[ref~objectId]
  if p==.nil | suspended then return .StorageZoneDecision~new(.false)
  if p~digest\==ref~digest then return .StorageZoneDecision~new(.false)
  do id over route
    ep=self~endpoint(id)
    if ep==.nil then return .StorageZoneDecision~new(.false)
    if \p~permits(ep~countries) then return .StorageZoneDecision~new(.false)
  end
  return .StorageZoneDecision~new(.true)
