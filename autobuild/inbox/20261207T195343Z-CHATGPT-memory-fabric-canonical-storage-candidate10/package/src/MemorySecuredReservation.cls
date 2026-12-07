/* Architecture: Tom Dyer; implementation: ChatGPT.
 * Actual protected allocation surface for ApplicationAuthorization dev4.
 * Construct and admit only in trusted service bootstrap. No client supplied
 * resource, provider, role, scope, or authority; only scalar byte count.
 */
::requires 'AlchemyObject.cls'
::requires 'ApplicationAuthorization.cls'
::requires 'MemoryZonedFabric.cls'

::class MemorySecuredReservation public subclass AlchemyObject
::method init
  expose fabric jobId jobGeneration providerId scope
  use strict arg sealer,authority,fabric,jobId,jobGeneration,providerId,scope
  if scope==.nil | scope\==fabric~reservationScope(jobId,jobGeneration,providerId) then raise syntax 88.900 array('MEMORY_SCOPE_DENIED')
  self~init:super(memoryReservationMetadata(),sealer,authority)
::method reserve protected
  expose fabric jobId jobGeneration providerId scope
  use strict arg bytes
  /* Real METHOD checkpoint has already checked the current role binding.
   * The resource must still have this exact current sovereign scope.
   * Return detached scalar status only, not a provider or registry handle. */
  if fabric~reserve(jobId,jobGeneration,providerId,bytes,scope) then return 'RESERVED'
  return 'RESERVATION_DENIED'

::routine memoryReservationMetadata
  d=.directory~new
  d['PURPOSE']='Sovereign job reservation on one admitted MI/MU resource'
  d['PACKAGE_VERSION']='0.1-candidate8'
  d['AUTHORSHIP']=.array~of('Tom Dyer (architecture)','ChatGPT (implementation)')
  d['STANDARDS']=.array~of('Alchemy Secured Dispatch dev4','Storage Fabric zoning')
  d['DESIGN_LIMITATIONS']=.array~of('Trusted host scope/admission and private registry required; distributed commit fencing not qualified')
  return d
