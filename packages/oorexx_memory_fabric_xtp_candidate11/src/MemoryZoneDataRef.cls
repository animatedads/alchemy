/* Shared storage.fabric.zoning/0.1 data identity for immutable memory versions.
 * A stable generation-specific ID avoids overwriting a predecessor policy when
 * bytes or owner incarnation change. Digest is computed by trusted owner
 * service before publishing verified residency; never trust wire assertions.
 */
::class MemoryZoneDataRef public
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg fabric,kind,subject,generation,digestArg
  numeric digits 20
  if fabric=='' | subject=='' | \datatype(generation,'W') | generation<1 then raise syntax 88.900 array('MEMORY_ZONE_ID_REQUIRED')
  if kind\=='JOB' & kind\=='BLOCK' then raise syntax 88.900 array('MEMORY_ZONE_KIND_INVALID')
  generation=generation+0
  objectId='MEMORY:'||kind||':'||fabric~c2x||':'||subject~c2x||':'||generation
  digest=self~canonicalDigest(digestArg)
::method canonicalDigest class
  use strict arg d
  if \d~isA(.String) then raise syntax 88.900 array('MEMORY_ZONE_DIGEST_REQUIRED')
  d=d~lower
  if d~length<>71 | d~left(7)\=='sha256:' then raise syntax 88.900 array('MEMORY_ZONE_DIGEST_REQUIRED')
  if d~substr(8)~verify('0123456789abcdef')<>0 then raise syntax 88.900 array('MEMORY_ZONE_DIGEST_REQUIRED')
  return d
::method canonicalDigest
  use strict arg d
  return .MemoryZoneDataRef~canonicalDigest(d)

::class MemoryZonedBlockRef public subclass MemoryFabricBlockRef
::attribute digest get
::method init
  expose digest
  use strict arg blockId,generation,providerId,offset,length,recoveryClass,recoveryRef,ownerEpoch,digestArg
  self~init:super(blockId,generation,providerId,offset,length,recoveryClass,recoveryRef,ownerEpoch)
  digest=.MemoryZoneDataRef~canonicalDigest(digestArg)
::method canonical
  expose digest
  return self~canonical:super||';digest='||digest

/* Trusted policy issuer only. The current policy book must be populated by
 * Security Manager's authenticated estate authority. All inputs are exact
 * verified data refs from the scheduler/owner's lineage, not a user list. */
::class MemoryZoneDerivedPolicy public
::method derive class
  use strict arg book,outputRef,inputs,evidenceRef
  if \book~isA(.StorageZoneBook) | \outputRef~isA(.MemoryZoneDataRef) | \inputs~isA(.Array) then raise syntax 88.900 array('MEMORY_ZONE_LINEAGE_REQUIRED')
  revision=book~generation
  policies=.array~new
  do input over inputs
    p=book~policy(input)
    if p==.nil then raise syntax 88.900 array('MEMORY_ZONE_INPUT_POLICY_MISSING')
    policies~append(p)
  end
  derived=.StorageZonePolicy~derive(outputRef~objectId,outputRef~digest,policies,evidenceRef)
  if book~generation\==revision | book~suspended then raise syntax 88.900 array('MEMORY_ZONE_AUTHORITY_CHANGED')
  return derived
::requires 'MemoryFabric.cls'
::requires 'StorageZoning.cls'
