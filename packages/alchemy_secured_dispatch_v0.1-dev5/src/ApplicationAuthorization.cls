/* Supported application integration API. Configuration is trusted authority
 * administration, never a gateway/handler object or a transport endpoint.
 * There is no application permission evaluator: both query and invocation
 * use the existing SecuredDispatch/Access Roles/PermissionAuthority stack.
 */
::requires "SecuredAdapters.cls"
::requires "AuthorizationZones.cls"

::class AuthorizationConfiguration public
::method init
  expose catalogue definitions ceilings routes fields bindings entryPolicy authority sealed zoneAuthority domainZones dataRequirements
  use strict arg family,version,author,approver,effectiveFrom=(.DateTime~new),effectiveUntil=.nil,bindingStore=.nil,zoneAuthority=.nil,legacyUnzoned=.false
  if zoneAuthority == .nil & legacyUnzoned \== .true then raise syntax 88.900 array("Zone authority required; legacyUnzoned must be explicit")
  if zoneAuthority \== .nil & legacyUnzoned == .true then raise syntax 88.900 array("Conflicting zonal configuration")
  domainZones = .directory~new
  dataRequirements = .directory~new
  family = .RoleCanonical~exact(family)
  author = .RoleCanonical~exact(author)
  approver = .RoleCanonical~exact(approver)
  catalogue = .RoleCatalogue~new(family,version)
  entryPolicy = .AccessControlPolicy~new(family||":ENTRY",version,"DENY",effectiveFrom,effectiveUntil,author,approver)
  definitions = .directory~new
  ceilings = .directory~new
  routes = .directory~new
  fields = .directory~new
  if bindingStore == .nil then bindings = .RoleBindingStore~new
  else bindings = bindingStore
  authority = .nil
  sealed = .false
::method requireDraft private
  expose sealed
  if sealed then raise syntax 88.900 array("Authorization configuration sealed")
::method defineDomain
  expose ceilings routes fields domainZones dataRequirements zoneAuthority
  use strict arg domainId,countries=.nil
  self~requireDraft
  domainId = .RoleCanonical~exact(domainId)
  if ceilings~hasIndex(domainId) then raise syntax 88.900 array("Duplicate domain")
  if zoneAuthority \== .nil then countries = .AuthorizationZoneRules~canonical(countries)
  else if countries \== .nil then raise syntax 88.900 array("Zone authority required")
  domainZones[domainId] = countries
  dataRequirements[domainId] = .table~new
  ceilings[domainId] = .ScopeCeiling~new(domainId)
  routes[domainId] = .ActionMap~new
  fields[domainId] = .table~new
  return self
::method requireDomain private
  expose ceilings
  use strict arg domainId
  domainId = .RoleCanonical~exact(domainId)
  if \ceilings~hasIndex(domainId) then raise syntax 88.900 array("Unknown authorization domain")
  return domainId
::method allowSurface
  expose ceilings
  use strict arg domainId,classPattern,methodPattern
  self~requireDraft
  domainId = self~requireDomain(domainId)
  ceilings[domainId]~allow(classPattern,methodPattern)
  return self
::method defineRole
  expose definitions zoneAuthority
  use strict arg roleId,version,description="",countries=.nil
  self~requireDraft
  roleId = .RoleCanonical~exact(roleId)
  if definitions~hasIndex(roleId) then raise syntax 88.900 array("Duplicate role")
  if zoneAuthority \== .nil then countries = .AuthorizationZoneRules~canonical(countries)
  else if countries \== .nil then raise syntax 88.900 array("Zone authority required")
  definitions[roleId] = .RoleDefinition~new(roleId,version,description,countries)
  return self
::method grant
  expose definitions
  use strict arg roleId,grantId,priority,action,classPattern,methodPattern,scopeTemplate="*",maxDisposition="ALLOW",requiredConstraint=""
  self~requireDraft
  roleId = .RoleCanonical~exact(roleId)
  if \definitions~hasIndex(roleId) then raise syntax 88.900 array("Unknown role")
  definitions[roleId]~addGrant(.RoleGrant~new(grantId,priority,action,classPattern,methodPattern,scopeTemplate,maxDisposition,requiredConstraint)~seal)
  return self
::method entryRule
  expose entryPolicy
  use strict arg domainId,ruleId,priority,action,principalPattern="*",attributes=(.directory~new)
  self~requireDraft
  domainId = self~requireDomain(domainId)
  ruleId = .RoleCanonical~exact(ruleId)
  principalPattern = .RoleCanonical~pattern(principalPattern)
  if \datatype(priority,"W") then raise syntax 88.900 array("Whole priority required")
  if action~class \== .String then raise syntax 88.900 array("Invalid entry action")
  action = action~upper
  if action \== "ALLOW" & action \== "DENY" then raise syntax 88.900 array("Invalid entry action")
  if attributes~class \== .Directory then raise syntax 88.900 array("Entry attributes must be a Directory")
  rule = .AccessControlRule~new(ruleId,priority,action,principalPattern,domainId,"FRONT_DOOR")
  /* All positive admission rules require trusted ACTIVE account state.
   * Prevent accidental weakening by an application rule. Deny rules can
   * match any state. Authentication evidence, not transport data, supplies it. */
  do name over attributes~allIndexes
    name = .RoleCanonical~exact(name)
    if action == "ALLOW" & name == "ACCOUNT_STATE" & attributes[name] \== "ACTIVE" then raise syntax 88.900 array("ALLOW requires ACTIVE account state")
    if \rule~requireAttribute(name,.RoleCanonical~pattern(attributes[name])) then raise syntax 88.900 array("Invalid entry attribute")
  end
  if action == "ALLOW" then do
    if \rule~requireAttribute("ACCOUNT_STATE","ACTIVE") then raise syntax 88.900 array("Invalid account state rule")
  end
  if \entryPolicy~addRule(rule~seal) then raise syntax 88.900 array("Duplicate or invalid entry rule")
  return self
::method action
  expose routes fields dataRequirements
  use strict arg domainId,frontDoor,name,kind,methodName,argFields=(.array~new),dataRequired=.true
  self~requireDraft
  domainId = self~requireDomain(domainId)
  if frontDoor~class \== .String | name~class \== .String | frontDoor == "" | name == "" then raise syntax 88.900 array("Invalid action identity")
  if argFields~class \== .Array then raise syntax 88.900 array("Invalid argument fields")
  if argFields~dimension > 1 | argFields~items \== argFields~size then raise syntax 88.900 array("Argument fields must be dense")
  seen = .table~new
  do field over argFields
    if field~class \== .String | field == "" then raise syntax 88.900 array("Invalid argument field")
    if seen~hasIndex(field) then raise syntax 88.900 array("Duplicate argument field")
    seen[field] = .true
  end
  if dataRequired \== .true & dataRequired \== .false then raise syntax 88.900 array("Explicit logical dataRequired flag required")
  routes[domainId]~add(frontDoor,name,kind,methodName)
  dataRequirements[domainId][.RoleCanonical~field("FRONT",frontDoor)||.RoleCanonical~field("NAME",name)] = dataRequired
  byDoor = fields[domainId]
  if \byDoor~hasIndex(frontDoor) then byDoor[frontDoor] = .table~new
  byDoor[frontDoor][name] = argFields~copy
  return self
::method seal
  expose catalogue definitions ceilings routes entryPolicy bindings authority sealed
  if sealed then return self
  do role over definitions~allItems
    catalogue~addRole(role~seal)
  end
  catalogue~seal
  do domainId over ceilings~allIndexes
    ceilings[domainId]~seal
    routes[domainId]~seal
  end
  entryPolicy~seal
  authority = .RoleAuthority~new(catalogue,bindings,ceilings~allItems)
  sealed = .true
  return self
::method bindRole
  expose definitions bindings sealed zoneAuthority
  use strict arg bindingId,principalId,roleId,scope,validFrom,validUntil,grantedBy,countries=.nil
  /* Trusted role administrator only; role assignment is not authorization
   * to assign roles. Do not hand this object to business or gateway code. */
  if \sealed then raise syntax 88.900 array("Seal rule configuration before assigning roles")
  roleId = .RoleCanonical~exact(roleId)
  if \definitions~hasIndex(roleId) then return .false
  if zoneAuthority \== .nil then do
    countries = .AuthorizationZoneRules~canonical(countries)
    roleCountries = definitions[roleId]~zoneCountries
    if roleCountries \== "GLOBAL" & countries == "GLOBAL" then return .false
    if \ .AuthorizationZoneRules~permits(roleCountries,countries) then return .false
  end
  else if countries \== .nil then raise syntax 88.900 array("Zone authority required")
  return bindings~bind(.RoleBinding~new(bindingId,principalId,roleId,scope,validFrom,validUntil,grantedBy,countries)~seal)
::method revokeRole
  expose bindings sealed
  use strict arg bindingId,at,revokedBy
  if \sealed then raise syntax 88.900 array("Configuration not sealed")
  return bindings~revoke(bindingId,at,revokedBy)
::method bindingSnapshot
  expose bindings
  return bindings~snapshot
::method start
  expose routes fields authority entryPolicy sealed zoneAuthority domainZones dataRequirements
  use strict arg domainId,authenticator,surfaceFactory,resolverFactory,authRing,accessAuthority,permissionAuthority,gatewayPackages,capabilityBroker=.nil
  if \sealed then raise syntax 88.900 array("Configuration not sealed")
  domainId = self~requireDomain(domainId)
  zoneGate = .nil
  if zoneAuthority \== .nil then zoneGate = .AuthorizationZoneGate~new(zoneAuthority,domainZones[domainId],dataRequirements[domainId])
  dispatcher = .SessionDispatcher~new(domainId,authenticator,authority,routes[domainId],surfaceFactory,resolverFactory,authRing,entryPolicy,accessAuthority,permissionAuthority,gatewayPackages,capabilityBroker,zoneGate)
  return .ApplicationAuthorization~new(dispatcher,fields[domainId])

/* A live application/domain service. Only the host creates sessions and
 * binds credentials. No mutators, role store, catalogue, target, manager,
 * or arbitrary method-send API escapes this object. */
::class ApplicationAuthorization public
::method init
  expose dispatcher fieldMappings
  use strict arg dispatcher,mappings
  fieldMappings = .table~new
  do frontDoor over mappings~allIndexes
    byName = .table~new
    do actionName over mappings[frontDoor]~allIndexes
      byName[actionName] = mappings[frontDoor][actionName]~copy
    end
    fieldMappings[frontDoor] = byName
  end
::method session
  expose dispatcher fieldMappings
  use strict arg credential,frontDoor
  if frontDoor~class \== .String | \fieldMappings~hasIndex(frontDoor) then raise syntax 88.900 array("Front door not configured for this domain")
  if frontDoor == "mcp" then ingress = .McpSecuredAdapter~new(dispatcher,credential)
  else ingress = .SecuredIngress~new(dispatcher,credential,frontDoor)
  do actionName over fieldMappings[frontDoor]~allIndexes
    ingress~bind(actionName,fieldMappings[frontDoor][actionName])
  end
  return ingress~seal
::method auditEvents
  expose dispatcher
  /* Host-only audit access; supply bound ingress, not the service, to gateways. */
  return dispatcher~auditEvents
