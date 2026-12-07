/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Trusted host adapter for canonical Secured Dispatch dev6+.
 * Not a permission engine: one live shared book, exact verified operation
 * metadata, and the existing canonical ApplicationAuthorization compiler.
 * Never expose the adapter, registration, proof resolver or context to a
 * gateway. The resolver MUST bind the authenticated session to actual
 * accepted transport evidence (not an identity or claimed scalar).
 */
::requires 'ApplicationAuthorization.cls'
::options digits 30
::class MemoryRoleZoneAuthority public
::method init
  expose authority proofResolver bindings sealed
  use strict arg authority,proofResolver
  if authority==.nil | proofResolver==.nil then raise syntax 88.900 array('MEMORY_ROLE_AUTHORITY_REQUIRED')
  if \authority~zoneBook~isA(.StorageZoneBook) | \proofResolver~hasMethod('PROOFFOR') then raise syntax 88.900 array('MEMORY_ROLE_AUTHORITY_REQUIRED')
  bindings=.IdentityTable~new
  sealed=.false
::method zoneBook
  expose authority
  return authority~zoneBook
::method bind
  expose bindings sealed
  use strict arg target,source,domain,door,action,methodName
  if sealed | bindings~hasIndex(target) then raise syntax 88.900 array('MEMORY_ROLE_BINDING_SEALED_OR_DUPLICATE')
  if \target~isA(.AlchemyObject) then raise syntax 88.900 array('MEMORY_ROLE_TARGET_REQUIRED')
  if methodName\=='READPAGE' & methodName\=='RESERVE' then raise syntax 88.900 array('MEMORY_ROLE_METHOD_UNSUPPORTED')
  if source~methodName\==methodName then raise syntax 88.900 array('MEMORY_ROLE_SOURCE_MISMATCH')
  bindings[target]=.array~of(source,.RoleCanonical~exact(domain),door,action,methodName)
  return self
::method seal
  expose sealed
  sealed=.true
  return self
::method contextFor
  expose bindings sealed proofResolver
  use strict arg credential,principal,domain,door,action,target,methodName,args
  signal on any name denied
  if \sealed | \bindings~hasIndex(target) then return .nil
  b=bindings[target]
  if b[2]\==domain | b[3]\==door | b[4]\==action | b[5]\==methodName then return .nil
  proof=proofResolver~proofFor(credential,principal,domain,door)
  if proof==.nil then return .nil
  c=b[1]~current(principal,proof,args)
  if c==.nil then return .nil
  book=self~zoneBook
  if c['BOOK']\==book | c['BOOK_GENERATION']\==book~generation then return .nil
  if book~suspended then return .nil
  e=.directory~new
  e['VERIFIED']=.true
  e['FROM']=self~dateAt(c['FROM']); e['UNTIL']=self~dateAt(c['UNTIL'])
  /* Include the exact generation and time bounds. The source has already
   * compared the complete physical scope against its admitted resource. This
   * makes suspend/resume or same-country evidence replacement observable
   * by dev6's pre-method and post-PermissionAuthority evidence comparison. */
  e['REVISION']=.RoleCanonical~field('BOOK_GENERATION',c['BOOK_GENERATION'])||.RoleCanonical~field('REVISION',c['REVISION'])||.RoleCanonical~field('FROM',c['FROM'])||.RoleCanonical~field('UNTIL',c['UNTIL'])
  e['PRINCIPAL']=principal; e['DOMAIN']=domain; e['FRONT_DOOR']=door; e['ACTION']=action
  e['OBJECT_ID']=target~alchemyObjectId:.AlchemyObject; e['METHOD']=methodName
  do k over .array~of('WORKGROUP','PROFILE','INGRESS_ENDPOINT','EXECUTION_ENDPOINT','INGRESS_FOOTPRINT','EXECUTION_FOOTPRINT','FORWARD_ROUTE','REVERSE_ROUTE','DATA')
    e[k]=c[k]
  end
  if self~zoneBook\==book | book~generation\==c['BOOK_GENERATION'] then return .nil
  return e
  denied: return .nil
::method dateAt private
  use strict arg ms
  if \datatype(ms,'W') | ms<0 then raise syntax 88.900 array('MEMORY_ROLE_TIME_INVALID')
  return .DateTime~fromTicks(ms%1000)+.TimeSpan~new(0,0,0,0,(ms//1000)*1000)
