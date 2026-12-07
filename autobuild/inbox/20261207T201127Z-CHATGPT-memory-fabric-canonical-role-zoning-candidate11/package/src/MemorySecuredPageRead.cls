/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Trusted owner-side native read implementation. A derived page digest
 * index is accepted ONLY after matching the authoritative whole-block
 * SHA-256. No client-supplied hashes or raw native handles.
 */
::requires 'AlchemyObject.cls'
::requires 'MemoryRoleZoneAuthority.cls'
::requires 'MemoryXtpReadIngress.cls'
::requires 'MemoryZoneGate.cls'
::requires 'MemoryFabricMemoryBlock.cls'
::requires 'crypto.cls'

::class MemoryVerifiedNativePages public
::method init
  expose bag handle attachment ref providerId providerGeneration bootId pageBytes pageHashes poisoned
  use strict arg bag,handle,attachment,ref,provider,pageBytes
  numeric digits 20
  if \ref~isA(.MemoryZonedBlockRef) | \bag~isA(.MemoryBlockBag) | \handle~isA(.MemoryBlockHandle) | \attachment~isA(.MemoryBlockAttachment) then raise syntax 88.900 array('MEMORY_NATIVE_SOURCE_REQUIRED')
  if \datatype(pageBytes,'W') | pageBytes<1 | pageBytes>524288 then raise syntax 88.900 array('MEMORY_PAGE_BOUND')
  if ref~length<1 | ref~length>16777216 | ref~length//pageBytes\==0 | ref~length%pageBytes>65536 then raise syntax 88.900 array('MEMORY_BLOCK_VERIFICATION_BOUND')
  poisoned=.false
  providerId=provider~providerId; providerGeneration=provider~providerGeneration; bootId=provider~bootId
  if \self~matches(ref,provider) then raise syntax 88.900 array('MEMORY_NATIVE_IDENTITY_MISMATCH')
  pageHashes=.table~new
  whole=.SHA256~new
  do offset=0 to ref~length-1 by pageBytes
    bytes=bag~readBytesFor(attachment,handle,pageBytes,offset)
    if bytes==.nil then raise syntax 88.900 array('MEMORY_NATIVE_READ_FAILED')
    if bytes~length\==pageBytes then raise syntax 88.900 array('MEMORY_NATIVE_SHORT_READ')
    whole~update(bytes)
    pageHashes[offset]=.SHA256~new(bytes)~digest
  end
  if ('sha256:'||whole~digest)\==ref~digest then raise syntax 88.900 array('MEMORY_BLOCK_DIGEST_MISMATCH')
  if \self~matches(ref,provider) then raise syntax 88.900 array('MEMORY_NATIVE_SOURCE_CHANGED')
::method matches package
  expose bag handle attachment ref providerId providerGeneration bootId poisoned
  use strict arg block,provider
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if poisoned then return .false
  if \block~isA(.MemoryZonedBlockRef) then return .false
  if block~blockId\==ref~blockId | block~generation\==ref~generation | block~providerId\==ref~providerId then return .false
  if block~offset\==ref~offset | block~length\==ref~length | block~ownerEpoch\==ref~ownerEpoch then return .false
  if block~digest\==ref~digest | block~recoveryClass\==ref~recoveryClass | block~recoveryRef\==ref~recoveryRef then return .false
  if provider~providerId\==providerId | ref~providerId\==providerId then return .false
  if provider~providerGeneration\==providerGeneration | provider~bootId\==bootId then return .false
  if provider~muId\==bag~muId | provider~membershipEpoch\==bag~ownerEpoch then return .false
  if ref~ownerEpoch\==bag~ownerEpoch | handle~ownerEpoch\==ref~ownerEpoch then return .false
  if handle~blockId\==ref~blockId | handle~generation\==ref~generation then return .false
  if handle~offset\==ref~offset | handle~length\==ref~length then return .false
  return bag~validate(handle) & bag~validateAttachment(attachment)
  denied: return .false
::method readVerified package
  expose bag handle attachment pageBytes pageHashes poisoned
  use strict arg offset,length
  numeric digits 20
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if poisoned then return .nil
  if \datatype(offset,'W') | \datatype(length,'W') then return .nil
  offset=offset+0
  if length\==pageBytes | \pageHashes~hasIndex(offset) then return .nil
  bytes=bag~readBytesFor(attachment,handle,length,offset)
  if bytes==.nil then signal denied
  if bytes~length\==length then signal denied
  if .SHA256~new(bytes)~digest\==pageHashes[offset] then signal denied
  return bytes
  denied: poisoned=.true; return .nil

/* Scope is derived from the admission permit, never from a client action.
 * The same certified peer is required at the dispatcher factory as well as
 * the XTP authenticator. Return bounded detached hex only to authenticated
 * service ingress; no native handle, cached grant or Queue Fabric payload. */
::class MemorySecuredPageRead public subclass AlchemyObject
::method init
  expose permit source clock scope
  use strict arg sealer,authority,permit,source,clock,scope
  if \permit~isA(.MemoryXtpReadPermit) | \source~isA(.MemoryVerifiedNativePages) then raise syntax 88.900 array('MEMORY_READ_SOURCE_REQUIRED')
  c=permit~readContext(clock~epochMilliseconds)
  if c==.nil | scope==.nil then raise syntax 88.900 array('MEMORY_READ_SCOPE_DENIED')
  if c['SCOPE']\==scope | \source~matches(c['BLOCK'],c['PROVIDER']) then raise syntax 88.900 array('MEMORY_READ_SCOPE_DENIED')
  self~init:super(memoryPageMetadata(),sealer,authority)
::method readPage protected
  expose permit source clock scope
  use strict arg offset,length
  numeric digits 20
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if \datatype(offset,'W') | \datatype(length,'W') then return 'READ_DENIED'
  offset=offset+0; length=length+0
  if length<1 | length>524288 then return 'READ_DENIED'
  c=permit~pageContext(offset,length,clock~epochMilliseconds)
  if c==.nil then return 'READ_DENIED'
  if c['SCOPE']\==scope | \source~matches(c['BLOCK'],c['PROVIDER']) then return 'READ_DENIED'
  bytes=source~readVerified(offset,length)
  if bytes==.nil then return 'READ_DENIED'
  /* Revalidate current identity/key/ACL, lease, digest policy, full route
   * and exact scope before exposing the verified bytes to the service. */
  c=permit~pageContext(offset,length,clock~epochMilliseconds)
  if c==.nil then return 'READ_DENIED'
  if c['SCOPE']\==scope | \source~matches(c['BLOCK'],c['PROVIDER']) then return 'READ_DENIED'
  return bytes~c2x
  denied: return 'READ_DENIED'

/* Trusted bootstrap creates this single-permit registry. Cross-principal
 * requests cannot select a different admitted read object by verb or role.
 * The central principal ID convention is canonical uppercase. */
::class MemoryReadSurfaceFactory public
::method init
  expose registry principal domain
  use strict arg sealer,authority,permit,source,clock,domain,zoneAuthority,door='xtp',action='read-page',kind='PAGE'
  c=permit~readContext(clock~epochMilliseconds)
  if c==.nil then raise syntax 88.900 array('MEMORY_READ_CONTEXT_DENIED')
  principal=.RoleCanonical~exact(permit~identity)
  domain=.RoleCanonical~exact(domain)
  target=.MemorySecuredPageRead~new(sealer,authority,permit,source,clock,c['SCOPE'])
  registry=.SecuredSurfaceRegistry~new
  registry~admit(kind,target,c['SCOPE'],.array~of('READPAGE'))
  zoneAuthority~bind(target,.MemoryReadRoleContext~new(permit,clock),domain,door,action,'READPAGE')
  registry~seal
::method forPrincipal
  expose registry principal domain
  use strict arg p,d
  if p\==principal | d\==domain then return .nil
  return registry

::class MemoryReadRoleContext
::constant methodName 'READPAGE'
::method init
  expose permit clock
  use strict arg permit,clock
::method current
  expose permit clock
  use strict arg principal,proof,args
  if \permit~matchesTransport(principal,proof) then return .nil
  if args~class\==.Array | args~size\==2 | args~items\==2 then return .nil
  return permit~pageContext(args[1],args[2],clock~epochMilliseconds)

::routine memoryPageMetadata
  d=.directory~new
  d['PURPOSE']='Verified native memory page read for one authenticated sovereign route'
  d['PACKAGE_VERSION']='0.1-candidate11'
  d['AUTHORSHIP']=.array~of('Tom Dyer (architecture)','ChatGPT (implementation)')
  d['STANDARDS']=.array~of('Alchemy Secured Dispatch dev6','Storage Fabric zoning')
  d['DESIGN_LIMITATIONS']=.array~of('Bounded owner-side verification, trusted bootstrap and private native bag; no live XTP transmit or distributed commit claim')
  return d
