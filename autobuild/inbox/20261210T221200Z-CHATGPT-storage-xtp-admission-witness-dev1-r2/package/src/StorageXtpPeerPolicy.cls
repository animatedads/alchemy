/* Architecture Tom Dyer. Coding ChatGPT.
 * Storage host-side policy for native XTP dev38 evidence. No crypto, wire
 * protocol, endpoint inference, or authentication implementation here.
 * A principal/key is bound to exactly one commissioned Storage peer.
 * Call only with evidence obtained directly from an accepted native session.
 * A directory supplied by a requester is NOT an authentication proof.
 */
::class StorageXtpPeerPolicy public
::attribute service get
::method init
  expose service source bindings sealed
  use strict arg service,source='ldap'
  if service=='' | (source\=='ldap' & source\=='file') then raise syntax 88.900 array('XTP_STORAGE_POLICY_CONFIGURATION')
  bindings=.directory~new; sealed=.false
::method bind
  expose bindings sealed
  use strict arg principal,keyId,peer
  if sealed then raise syntax 88.900 array('XTP_STORAGE_POLICY_SEALED')
  if principal=='' | principal=='-' | peer=='' | keyId~length<>16 | keyId~verify('0123456789abcdef')<>0 then raise syntax 88.900 array('XTP_STORAGE_BINDING_INVALID')
  if bindings~hasIndex(keyId) then raise syntax 88.900 array('XTP_STORAGE_KEY_ALREADY_BOUND')
  bindings[keyId]=.array~of(principal,peer)
::method seal
  expose sealed
  sealed=.true
  return self
::method peerFor
  expose service source bindings sealed
  use strict arg e,role,nowMs
  numeric digits 30
  signal on syntax name deny
  if \sealed | \e~isA(.Directory) then return .nil
  if role\=='acceptor' & role\=='opener' then return .nil
  if \datatype(nowMs,'W') | nowMs<1 then return .nil
  do pair over .array~of('SCHEMA xtp.protection.evidence/1','BOUND session','OPEN 1','PROTECTION encrypt','PROFILE encrypt','KEYSTATE active')
    parse var pair k v
    if e[k]\==v then return .nil
  end
  if e['ROLE']\==role | e['SERVICE']\==service | e['KEYSOURCE']\==source then return .nil
  if e['SUITE']\=='aes256gcm' & e['SUITE']\=='chacha20poly1305' then return .nil
  if e['KEYSUITE']\==e['SUITE'] then return .nil
  k=e['KEYID']; if k==.nil then return .nil
  if \bindings~hasIndex(k) then return .nil
  b=bindings[k]; if e['KEYPRINCIPAL']\==b[1] then return .nil
  /* XTP native validity values are milliseconds, not DateTime seconds.
   * Reject unbounded, expired and future keys, even for GLOBAL data. */
  before=e['KEYNOTBEFOREMS']; until=e['KEYNOTAFTERMS']; at=e['ATMS']
  if \datatype(before,'W') | \datatype(until,'W') | \datatype(at,'W') then return .nil
  if before<1 | until<=before | nowMs<before | nowMs>=until then return .nil
  if at<before | at>=until | at>nowMs | nowMs-at>1000 then return .nil
  return b[2]
deny:
  return .nil
