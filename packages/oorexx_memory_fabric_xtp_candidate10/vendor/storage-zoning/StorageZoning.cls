/* Architecture: Tom Dyer. Coding: ChatGPT.
 * Storage/Memory Fabric residency contract. No network or provider inference.
 * The estate security authority alone may populate the policy/endpoint book.
 */
::options digits 30
::class StorageZoneDecision public
::attribute allowed get
::attribute code get
::method init
  expose allowed code
  use strict arg allowedArg, codeArg
  allowed=(allowedArg==.true)
  code=codeArg

::class StorageZoneCountries public
::method canonical class
  use strict arg values
  result=""
  do i=1 to words(values)
    country=word(values,i)~upper
    if length(country)<>2 then raise syntax 88.900 array("INVALID_COUNTRY_CODE")
    if verify(country,"ABCDEFGHIJKLMNOPQRSTUVWXYZ")<>0 then raise syntax 88.900 array("INVALID_COUNTRY_CODE")
    if wordpos(country,self~known)=0 then raise syntax 88.900 array("UNKNOWN_COUNTRY_CODE")
    if wordpos(country,result)=0 then result=strip(result country)
  end
  if result="" then raise syntax 88.900 array("EMPTY_COUNTRY_SET")
  return result
::method known class
  return "AD AE AF AG AI AL AM AO AQ AR AS AT AU AW AX AZ BA BB BD BE BF BG BH BI BJ BL BM BN BO BQ BR BS BT BV BW BY BZ CA CC CD CF CG CH CI CK CL CM CN CO CR CU CV CW CX CY CZ DE DJ DK DM DO DZ EC EE EG EH ER ES ET FI FJ FK FM FO FR GA GB GD GE GF GG GH GI GL GM GN GP GQ GR GS GT GU GW GY HK HM HN HR HT HU ID IE IL IM IN IO IQ IR IS IT JE JM JO JP KE KG KH KI KM KN KP KR KW KY KZ LA LB LC LI LK LR LS LT LU LV LY MA MC MD ME MF MG MH MK ML MM MN MO MP MQ MR MS MT MU MV MW MX MY MZ NA NC NE NF NG NI NL NO NP NR NU NZ OM PA PE PF PG PH PK PL PM PN PR PS PT PW PY QA RE RO RS RU RW SA SB SC SD SE SG SH SI SJ SK SL SM SN SO SR SS ST SV SX SY SZ TC TD TF TG TH TJ TK TL TM TN TO TR TT TV TW TZ UA UG UM US UY UZ VA VC VE VG VI VN VU WF WS YE YT ZA ZM ZW"
::method eu class
  return "AT BE BG HR CY CZ DK EE FI FR DE GR HU IE IT LV LT LU MT NL PL PT RO SK SI ES SE"
::method euUk class
  return self~eu "GB"

::class StorageZonePolicy public
::attribute objectId get
::attribute digest get
::attribute countries get
::attribute evidenceRef get
::attribute global get
::method init
  expose objectId digest countries evidenceRef global
  use strict arg idArg,digestArg,countriesArg,evidenceArg
  objectId=idArg~string
  digest=digestArg~string~lower
  evidenceRef=evidenceArg~string
  if objectId="" | digest="" | evidenceRef="" then raise syntax 88.900 array("ZONE_POLICY_IDENTITY_REQUIRED")
  global=(countriesArg=="GLOBAL")
  if global then countries="GLOBAL"
  else countries=.StorageZoneCountries~canonical(countriesArg)
::method permits
  expose countries global
  use strict arg countrySet
  if countrySet="" then return .false
  if global then return .true
  do i=1 to words(countrySet)
    if wordpos(word(countrySet,i),countries)=0 then return .false
  end
  return .true
::method derive class
  /* Derived bytes inherit the intersection, not the union, of every input. */
  use strict arg idArg,digestArg,inputs,evidenceArg
  intersection="GLOBAL"
  if inputs~items=0 then raise syntax 88.900 array("ZONE_INPUT_POLICY_REQUIRED")
  do policy over inputs
    if policy==.nil then raise syntax 88.900 array("ZONE_INPUT_POLICY_REQUIRED")
    if policy~global then iterate
    if intersection="GLOBAL" then intersection=policy~countries
    else do
      next=""
      do i=1 to words(intersection)
        c=word(intersection,i)
        if wordpos(c,policy~countries)>0 then next=strip(next c)
      end
      intersection=next
      if intersection="" then raise syntax 88.900 array("ZONE_INTERSECTION_EMPTY")
    end
  end
  return self~new(idArg,digestArg,intersection,evidenceArg)

::class StorageZoneEndpoint public
::attribute endpointId get
::attribute countries get
::attribute evidenceRef get
::attribute expiresAt get
::method init
  expose endpointId countries evidenceRef expiresAt
  use strict arg idArg,countriesArg,evidenceArg,expiresArg=0
  numeric digits 30
  if \expiresArg~datatype("W") | expiresArg<0 then raise syntax 88.900 array("ZONE_ENDPOINT_EXPIRY_INVALID")
  expiresAt=expiresArg
  endpointId=idArg~string
  evidenceRef=evidenceArg~string
  if endpointId="" | evidenceRef="" then raise syntax 88.900 array("ZONE_ENDPOINT_EVIDENCE_REQUIRED")
  countries=.StorageZoneCountries~canonical(countriesArg)

::method expired
  expose expiresAt
  numeric digits 30
  return expiresAt=0 | .DateTime~new~ticks>=expiresAt

::class StorageZoneBook public
::attribute generation get
::attribute suspended get
/* Private authority-owned registries, not caller-supplied request attributes.
 * Keys are typed stable identities, e.g. NODE:ed209, PROVIDER:uk-backup,
 * ROUTE:private-uk or WORKSPACE:pool-id. Country lists cover all locations
 * at which that endpoint/route can expose data, not just a primary region.
 */
::method init
  expose policies endpoints suspended generation
  generation=0
  policies=.table~new
  endpoints=.table~new
  suspended=.false
::method suspend
  expose suspended generation
  generation+=1
  suspended=.true
::method resume
  expose suspended generation
  generation+=1
  suspended=.false
::method quarantine
  expose policies endpoints suspended generation
  generation+=1
  policies~empty
  endpoints~empty
  suspended=.false
::method classification
  expose policies
  use strict arg id
  return policies[id]
::method endpoint
  expose endpoints suspended
  use strict arg id
  if suspended then return .nil
  ep=endpoints[id]
  if ep==.nil then return .nil
  if ep~expired then return .nil
  return ep
/* Explicit raw access for trusted resident persistence only. */
::method recordedEndpoint
  expose endpoints
  use strict arg id
  return endpoints[id]
::method recordedPolicy
  expose policies
  use strict arg ref
  policy=policies[ref~objectId]
  if policy==.nil then return .nil
  if policy~digest\==ref~digest~string~lower then return .nil
  return policy
::method recordedPolicies
  expose policies
  return policies~allItems
::method recordedEndpoints
  expose endpoints
  return endpoints~allItems
/* Canonical exact state for the irreversible-publication fence. Length
 * framing prevents delimiter ambiguities; no raw state leaves the host. */
::method canonicalState
  expose policies endpoints suspended generation
  text="STORAGE-ZONE-STATE/1|"||generation||"|"||suspended
  do id over policies~allIndexes~sort
    policy=policies[id]
    text||="|P"
    do field over .array~of(id,policy~digest,policy~countries,policy~evidenceRef)
      text||="|"||length(field)||":"||field
    end
  end
  do id over endpoints~allIndexes~sort
    ep=endpoints[id]
    text||="|E"
    do field over .array~of(id,ep~countries,ep~evidenceRef,ep~expiresAt)
      text||="|"||length(field)||":"||field
    end
  end
  return text
::method sameState
  expose policies endpoints
  use strict arg other
  if policies~items<>other~recordedPolicies~items | endpoints~items<>other~recordedEndpoints~items then return .false
  do policy over policies~allItems
    candidate=other~recordedPolicy(policy)
    if candidate==.nil then return .false
    if candidate~countries\==policy~countries | candidate~evidenceRef\==policy~evidenceRef then return .false
  end
  do ep over endpoints~allItems
    candidate=other~recordedEndpoint(ep~endpointId)
    if candidate==.nil then return .false
    if candidate~countries\==ep~countries | candidate~evidenceRef\==ep~evidenceRef | candidate~expiresAt\==ep~expiresAt then return .false
  end
  return .true
::method putPolicy
  expose policies generation
  use strict arg policy
  if \policy~isA(.StorageZonePolicy) then raise syntax 88.900 array("ZONE_POLICY_REQUIRED")
  policies[policy~objectId]=policy
  generation+=1
  return policy
::method policy
  expose suspended
  use strict arg ref
  if suspended then return .nil
  return self~recordedPolicy(ref)
::method allPolicies
  expose policies suspended
  if suspended then return .array~new
  return policies~allItems
::method putEndpoint
  expose endpoints generation
  use strict arg endpoint
  if \endpoint~isA(.StorageZoneEndpoint) then raise syntax 88.900 array("ZONE_ENDPOINT_REQUIRED")
  endpoints[endpoint~endpointId]=endpoint
  generation+=1
  return endpoint
::method removeEndpoint
  expose endpoints generation
  use strict arg endpointId
  generation+=1
  return endpoints~remove(endpointId)
::method allEndpoints
  expose endpoints suspended
  out=.array~new
  if suspended then return out
  do ep over endpoints~allItems
    if \ep~expired then out~append(ep)
  end
  return out
/* Earliest actual endpoint attestation expiry in Unix milliseconds for
 * allocator lease bounding. Zero is deny, not unlimited validity. */
::method routeExpiryMillis
  use strict arg route
  decision=self~checkRoute(route)
  if \decision~allowed then return 0
  minimum=.nil
  do id over route
    ep=self~endpoint(id)
    if ep==.nil then return 0
    if minimum==.nil then minimum=ep~expiresAt
    else if ep~expiresAt<minimum then minimum=ep~expiresAt
  end
  return minimum*1000
::method checkRoute
  expose endpoints suspended
  use strict arg route
  if suspended then return .StorageZoneDecision~new(.false,"ZONE_AUTHORITY_SUSPENDED")
  if route==.nil then return .StorageZoneDecision~new(.false,"ZONE_ROUTE_MISSING")
  if route~items=0 then return .StorageZoneDecision~new(.false,"ZONE_ROUTE_MISSING")
  do endpointId over route
    endpoint=endpoints[endpointId]
    if endpoint==.nil then return .StorageZoneDecision~new(.false,"ZONE_ENDPOINT_UNKNOWN")
    if endpoint~expired then return .StorageZoneDecision~new(.false,"ZONE_ENDPOINT_EXPIRED")
  end
  return .StorageZoneDecision~new(.true,"OK")
::method check
  expose endpoints suspended
  use strict arg ref,route
  if suspended then return .StorageZoneDecision~new(.false,"ZONE_AUTHORITY_SUSPENDED")
  if ref==.nil then return .StorageZoneDecision~new(.false,"ZONE_POLICY_MISSING")
  policy=self~policy(ref)
  if policy==.nil then return .StorageZoneDecision~new(.false,"ZONE_POLICY_MISSING")
  decision=self~checkRoute(route)
  if \decision~allowed then return decision
  do endpointId over route
    endpoint=endpoints[endpointId]
    if \policy~permits(endpoint~countries) then return .StorageZoneDecision~new(.false,"ZONE_FORBIDDEN")
  end
  return .StorageZoneDecision~new(.true,"OK")
::method checkLocation
  use strict arg ref,loc
  route=.array~of("PROVIDER:"||loc~providerId)
  if loc~nodeId<>"" then route~append("NODE:"||loc~nodeId)
  return self~check(ref,route)

/* Bound by trusted deployment to the actual source, transport, staging and
 * destination identities. Re-evaluation is live against the same book; the
 * checkpoint cannot grant permission. Never accept this object from a remote
 * requester or use it as a substitute for authenticated access authority. */
::class StorageZoneTransferGuard public
::method init
  expose book ref route
  use strict arg bookArg,refArg,routeArg
  book=bookArg
  ref=refArg
  route=routeArg~copy
::method check
  expose book ref route
  return book~check(ref,route)
::method includes
  expose route
  use strict arg endpointId
  return route~hasItem(endpointId)
::method checkRef
  expose book ref route
  use strict arg actualRef
  if ref~objectId\==actualRef~objectId then return .StorageZoneDecision~new(.false,"ZONE_REF_MISMATCH")
  if ref~digest~lower\==actualRef~digest~lower then return .StorageZoneDecision~new(.false,"ZONE_REF_MISMATCH")
  return book~check(ref,route)
