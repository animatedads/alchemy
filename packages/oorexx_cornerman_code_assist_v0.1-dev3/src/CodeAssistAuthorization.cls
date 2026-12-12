/* Architecture Tom Dyer. Code ChatGPT. Shared AuthorizationConfiguration
 * and StorageZoneBook; no second decision service. The trusted ingest
 * controller supplies exact immutable bytes from authorised storage.
 * Never return an index, graph, policy book, or surface to a gateway. */
::class CaTenantIndex public
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest graph
  use strict arg tenant,generation,shardTexts
  tenant=self~token(tenant); generation=self~token(generation)
  objectId="CORNERMAN:CODEASSIST:"||tenant||":"||generation
  if shardTexts~class\==.Array | shardTexts~items==0 then raise syntax 88.900 array("INDEX_SHARDS_REQUIRED")
  graph=.CaGraph~new
  hash=.SHA256~new("CODEASSIST-INDEX/3|"||objectId||"|")
  do raw over shardTexts
    if raw~class\==.String then raise syntax 88.900 array("INDEX_BYTES_REQUIRED")
    hash~update(raw~length||":"||raw)
    if graph~attach(.CaShard~fromText(raw))\=="OK" then raise syntax 88.900 array("ACTIVE_COMPONENT_CONFLICT")
  end
  digest=hash~digest~lower
::method token private
  use strict arg value
  if value~class\==.String then raise syntax 88.900 array("INDEX_ID")
  value=value~upper
  if value=="" | value~length>100 | value~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-")>0 then raise syntax 88.900 array("INDEX_ID")
  return value
::method register
  expose objectId digest
  use strict arg book,countries,policyId
  if \book~isA(.StorageZoneBook) then raise syntax 88.900 array("SHARED_ZONE_BOOK_REQUIRED")
  return book~putPolicy(.StorageZonePolicy~new(objectId,digest,countries,policyId))
::method dataRef
  expose objectId digest
  return .CaIndexRef~new(objectId,digest)
::method lookup
  expose graph
  use strict arg selector,limit
  return graph~lookup(selector,limit)
::method impact
  expose graph
  use strict arg selector,limit,depth
  return graph~impact(selector,limit,depth)
::method entrypoints
  expose graph
  use strict arg component,limit
  return graph~entrypoints(component,limit)
::method outbound
  expose graph
  use strict arg selector,limit
  return graph~outbound(selector,limit)
::method dependencies
  expose graph
  use strict arg component,limit
  return graph~dependencies(component,limit)
::method stats
  expose graph
  return graph~stats

::class CaIndexRef public
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId,digest

::class CaQuerySurface public subclass AlchemyObject
::method SURFACEMETHODS class
  return .array~of("LOOKUP","IMPACT","ENTRYPOINTS","OUTBOUND","DEPENDENCIES","STATS")
::method init
  expose index
  use strict arg sealer,capAuthority,index
  if \index~isA(.CaTenantIndex) then raise syntax 88.900 array("INDEX_REQUIRED")
  d=.directory~new
  d["PURPOSE"]="Pinned Code-Assist semantic index"
  d["PACKAGE_VERSION"]="0.1-dev3"
  d["AUTHORSHIP"]=.array~of("Tom Dyer","ChatGPT")
  d["STANDARDS"]=.array~of("ApplicationAuthorization","StorageZoneBook")
  d["DESIGN_LIMITATIONS"]=.array~of("Read-only observed source graph; no runtime safety proof")
  self~init:super(d,sealer,capAuthority)
::method LOOKUP protected
  expose index
  use strict arg selector,limit
  return index~lookup(selector,limit)
::method IMPACT protected
  expose index
  use strict arg selector,limit,depth
  return index~impact(selector,limit,depth)
::method ENTRYPOINTS protected
  expose index
  use strict arg component,limit
  return index~entrypoints(component,limit)
::method OUTBOUND protected
  expose index
  use strict arg selector,limit
  return index~outbound(selector,limit)
::method DEPENDENCIES protected
  expose index
  use strict arg component,limit
  return index~dependencies(component,limit)
::method STATS protected
  expose index
  return index~stats

/* Trusted configuration, not a transport-facing endpoint. No policy
 * decisions; uses the host's zonal domain, role and scope definitions.
 * The host's contextFor resolves the actual registered index.dataRef. */
::class CaQueryRoutes public
::method install class
  use strict arg cfg,domain,door,kind
  do name over .CaQuerySurface~SURFACEMETHODS
    cfg~allowSurface(domain,"CAQUERYSURFACE",name)
    select
      when name=="IMPACT" then fields=.array~of("selector","limit","depth")
      when name=="LOOKUP" | name=="OUTBOUND" then fields=.array~of("selector","limit")
      when name=="ENTRYPOINTS" | name=="DEPENDENCIES" then fields=.array~of("component","limit")
      otherwise fields=.array~new
    end
    cfg~action(domain,door,"codeassist."||name~lower,kind,name,fields,.true)
  end
  return cfg

::requires "CodeAssist.cls"
::requires "ApplicationAuthorization.cls"
::requires "AlchemyObject.cls"
::requires "StorageZoning.cls"
::requires "crypto.cls"
