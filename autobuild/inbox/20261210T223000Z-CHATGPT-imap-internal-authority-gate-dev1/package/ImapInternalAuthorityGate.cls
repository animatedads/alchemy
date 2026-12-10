/* Architecture Tom Dyer; ChatGPT. Internal authority admission, not an election
 * or route engine. The trusted host injects live route and atomic commit ports.
 * No cached epoch or heartbeat can authorize a mailbox operation. */
::options digits 30
::class ImapInternalAuthorityGate public
::method init
  expose service principal keyid role source routePort commitPort
  use strict arg service,principal,keyid,role,source,routePort=.nil,commitPort=.nil
  if service=="" | principal=="" | principal=="-" then raise syntax 88.900 array("IMAP_XTP_IDENTITY_REQUIRED")
  if keyid~length<>16 | keyid~verify("0123456789abcdef")<>0 | keyid=="0000000000000000" then raise syntax 88.900 array("IMAP_XTP_KEY_INVALID")
  if role\=="opener" & role\=="acceptor" then raise syntax 88.900 array("IMAP_XTP_ROLE_INVALID")
  if source\=="ldap" & source\=="file" then raise syntax 88.900 array("IMAP_XTP_KEY_SOURCE_INVALID")
::method sessionAllowed
  expose service principal keyid role source
  use strict arg socket
  signal on any name refused
  e=socket~evidence
  if e~class\==.Directory then return .false
  if e["SCHEMA"]\=="xtp.protection.evidence/1" | e["BOUND"]\=="session" then return .false
  if e["OPEN"]\=="1" | e["ROLE"]\==role then return .false
  if e["SERVICE"]\==service | e["KEYPRINCIPAL"]\==principal | e["KEYID"]\==keyid then return .false
  if e["PROTECTION"]\=="encrypt" | e["KEYSTATE"]\=="active" then return .false
  if e["KEYSOURCE"]\==source then return .false
  if e["SUITE"]\=="aes256gcm" & e["SUITE"]\=="chacha20poly1305" then return .false
  return .true
refused:
  return .false
::method execute
  expose service principal keyid role source routePort commitPort
  use strict arg socket,operation,requestId,epoch,requestBytes
  /* The ports are commissioned, trusted server-side collaborators only.
     Contract candidate: commitIfCurrent must perform a linearizable read or
     atomic quorum-committed mutation, including fresh path/key/auth checks at
     the authoritative boundary, dedup/fingerprint and result. No precheck
     followed by a local write is permitted. Never accept a cached grant. */
  if \self~sessionAllowed(socket) then return "NO XTP_SESSION_DENIED"
  if operation\=="READ" & operation\=="MUTATE" then return "NO INVALID_OPERATION"
  if requestId=="" | requestId~length>128 | requestId~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.")<>0 then return "NO INVALID_REQUEST_ID"
  if \epoch~datatype("W") | epoch<1 | epoch\==(epoch+0) then return "NO INVALID_EPOCH"
  if routePort==.nil then return "NO XTP_FORWARDING_UNQUALIFIED"
  if commitPort==.nil then return "NO QUORUM_AUTHORITY_UNAVAILABLE"
  signal on any name unavailable
  /* No authority or path proof is obtained from request bytes or the peer. */
  return commitPort~commitIfCurrent(routePort,socket,service,principal,keyid,role,source,operation,requestId,epoch,requestBytes)
unavailable:
  return "NO AUTHORITY_OUTCOME_UNKNOWN"
