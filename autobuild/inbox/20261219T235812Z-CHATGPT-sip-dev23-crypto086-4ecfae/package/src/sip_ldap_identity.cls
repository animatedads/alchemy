/* Optional SIP Digest credential provider over Identity Directory + Secret Broker.
 * LDAP/Identity remains identity and credential-metadata authority. Secret Broker
 * owns secret materialization. SIP receives only a short-lived value at the
 * native Digest-engine provisioning boundary and never stores the directory or
 * broker as part of a call/media object graph.
 */

::class SipLdapIdentityCredentialProvider subclass SipCredentialProvider public
::method init
  expose directory broker credentialType roles scope
  use strict arg directoryArg, brokerArg, credentialTypeArg = "SIP_DIGEST_SECRET", rolesArg = .nil, scopeArg = "SIP"
  directory = directoryArg
  broker = brokerArg
  credentialType = credentialTypeArg~string~upper
  roles = rolesArg
  scope = scopeArg
::method source
  return "LDAP_IDENTITY_SECRET_BROKER"
::method findPrincipal
  expose directory
  use strict arg username
  found = .nil
  do principal over directory~entriesOfKind("PRINCIPAL")
    if principal~loginName == username | principal~entityId == username then do
      if found <> .nil then return .nil
      found = principal
    end
  end
  if found == .nil then return .nil
  if found~state <> "ACTIVE" then return .nil
  return found
::method activeCredential
  expose directory credentialType
  use strict arg principalId
  now = .DateTime~new
  found = .nil
  do credential over directory~entriesOfKind("CREDENTIAL")
    if credential~ownerId <> principalId then iterate
    if credential~credentialType <> credentialType then iterate
    if credential~state <> "ACTIVE" then iterate
    if credential~validAt(now) then do
      if found <> .nil then return .nil
      found = credential
    end
  end
  return found
::method provision
  use strict arg server, username
  return self~provisionForMethod(server,username,"REGISTER")
::method provisionForMethod
  expose broker roles scope
  use strict arg server, username, sipMethod
  lease = .nil
  signal on any name provisionFailure
  principal = self~findPrincipal(username)
  if principal == .nil then do
      return .false
  end
  if roles <> .nil then do
    if \roles~active(principal~entityId,scope) then return .false
    current = roles~rolesFor(principal~entityId,scope)
    if current == .nil then return .false
    if current["SIP_" || sipMethod~upper] \== .true then return .false
  end
  return self~provisionPrincipal(server,username,principal)
provisionFailure:
  return .false

::method provisionPrincipal
  expose broker
  use strict arg server, username, principal
  lease = .nil
  signal on any name provisionFailure
  credential = self~activeCredential(principal~entityId)
  if credential == .nil then do
      return .false
  end
  lease = broker~acquire(credential~secretRef)
  if lease == .nil then do
      return .false
  end
  if \lease~ok then do
    if lease~hasMethod("RETIRE") then ignore = lease~retire
      return .false
  end
  material = lease~secretForTrustedConsumer
  if \material~ok then do
    ignore = lease~retire
      return .false
  end
  rcSet = server~credential(username, material~value~string)
  ignore = lease~retire
  return rcSet == 1
provisionFailure:
  signal on any name cleanupFailed
  if lease <> .nil then if lease~hasMethod("RETIRE") then ignore = lease~retire
cleanupFailed:
  return .false

/* Historical dev18 live-group adapter, retained for migration/fixture tests.
   The supported dev21 estate launcher uses SipZonalCredentialProvider instead. */
::class SipEstateCredentialProvider subclass SipLdapIdentityCredentialProvider public
::method init
  use strict arg directory, broker, roles, scope = "SIP"
  if roles == .nil | scope == "" then raise syntax 88.900 array("SIP live roles required")
  self~init:super(directory,broker,"SIP_DIGEST_SECRET",roles,scope)

::requires "sip.cls"
