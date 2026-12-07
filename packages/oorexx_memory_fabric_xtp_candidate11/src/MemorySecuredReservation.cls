/* Architecture: Tom Dyer; implementation: ChatGPT.
 * Canonical zonal ApplicationAuthorization dev6+ and exact resource scope.
 * The trusted host binds one actual session proof and job/provider resource.
 */
::options digits 30
::requires 'AlchemyObject.cls'
::requires 'MemoryRoleZoneAuthority.cls'
::requires 'MemoryZonedFabric.cls'

::class MemoryReservationAdmission public
::constant methodName 'RESERVE'
::attribute scope get
::method init
  expose fabric jobId jobGeneration providerId principal proof scope book bookGeneration expiresAt
  use strict arg fabric,jobId,jobGeneration,providerId,principal,proof
  if principal\==.RoleCanonical~exact(principal) | proof==.nil then raise syntax 88.900 array('MEMORY_RESERVATION_IDENTITY_REQUIRED')
  c=fabric~reservationRoleContext(jobId,jobGeneration,providerId,principal,proof)
  if c==.nil then raise syntax 88.900 array('MEMORY_RESERVATION_CONTEXT_DENIED')
  scope=c['SCOPE']; book=c['BOOK']; bookGeneration=c['BOOK_GENERATION']; expiresAt=c['UNTIL']
::method current
  expose fabric jobId jobGeneration providerId principal proof scope book bookGeneration expiresAt
  use strict arg actualPrincipal,actualProof,args
  signal on any name denied
  if principal\==actualPrincipal | proof\==actualProof then return .nil
  if book~generation\==bookGeneration then return .nil
  if args~class\==.Array | args~size\==1 | args~items\==1 then return .nil
  if \datatype(args[1],'W') | args[1]<1 then return .nil
  c=fabric~reservationRoleContext(jobId,jobGeneration,providerId,principal,proof)
  if c==.nil then return .nil
  if c['SCOPE']\==scope | c['BOOK']\==book | c['BOOK_GENERATION']\==bookGeneration then return .nil
  c['UNTIL']=min(expiresAt,c['UNTIL'])
  if c['NOW']>=c['UNTIL'] | book~generation\==bookGeneration then return .nil
  return c
  denied: return .nil
::method reserve package
  expose fabric jobId jobGeneration providerId principal proof
  use strict arg bytes
  c=self~current(principal,proof,.array~of(bytes))
  if c==.nil then return .false
  /* Independent recheck inside the protected operation before mutation.
   * This is not a cross-node atomic commitment transaction. */
  return fabric~reserve(jobId,jobGeneration,providerId,bytes,c['PROVIDER_SCOPE'],c['BOOK'],c['BOOK_GENERATION'])

::class MemorySecuredReservation public subclass AlchemyObject
::method init
  expose admission
  use strict arg sealer,authority,admission,zoneAuthority,domain,door,action
  if \admission~isA(.MemoryReservationAdmission) then raise syntax 88.900 array('MEMORY_RESERVATION_CONTEXT_REQUIRED')
  self~init:super(memoryReservationMetadata(),sealer,authority)
  zoneAuthority~bind(self,admission,domain,door,action,'RESERVE')
::method reserve protected
  expose admission
  use strict arg bytes
  if admission~reserve(bytes) then return 'RESERVED'
  return 'RESERVATION_DENIED'

::routine memoryReservationMetadata
  d=.directory~new
  d['PURPOSE']='Sovereign job reservation on one admitted MI/MU resource'
  d['PACKAGE_VERSION']='0.1-candidate11'
  d['AUTHORSHIP']=.array~of('Tom Dyer (architecture)','ChatGPT (implementation)')
  d['STANDARDS']=.array~of('Alchemy Secured Dispatch dev6','Storage Fabric zoning')
  d['DESIGN_LIMITATIONS']=.array~of('Trusted host proof binding, private registry and live data authority required; distributed commit fencing not qualified')
  return d
