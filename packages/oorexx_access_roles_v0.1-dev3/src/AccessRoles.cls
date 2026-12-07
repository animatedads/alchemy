/* Role compilation is not a new permission authority. It emits exact
 * PermissionRule instances for the existing Access Permissions v0.2 engine.
 * Wildcards are NEVER passed through to compiled subject/object/class/method:
 * they are expanded only over the finite, trusted, admitted surface catalogue.
 */
::requires "AccessPermissions.cls"

::class RoleCanonical public
::method exact class
  use strict arg s
  if s~class \== .String then raise syntax 88.900 array("Exact string required")
  if s == "" | s~pos("*") > 0 | s~pos("{") > 0 | s~pos("}") > 0 then raise syntax 88.900 array("Exact identifier required")
  return s~upper
::method pattern class
  use strict arg p
  if p~class \== .String then raise syntax 88.900 array("Pattern must be a string")
  if p == "" | p~countStr("*") > 1 | p~pos("{") > 0 | p~pos("}") > 0 then raise syntax 88.900 array("Single wildcard pattern required")
  return p~upper
::method matches class
  use strict arg value,p
  value = value~upper
  star = p~pos("*")
  if star == 0 then return value == p
  lhs = p~left(star-1)
  rhs = p~substr(star+1)
  if value~length < lhs~length + rhs~length then return .false
  return value~left(lhs~length) == lhs & value~right(rhs~length) == rhs
::method field class
  use strict arg k,v
  return .AccessPermissionsCanonical~field(k,v)
::method hash class
  use strict arg v
  return .AccessPermissionsCanonical~hash(v)

::class RoleGrant public
::attribute grantId get
::attribute priority get
::attribute action get
::attribute classPattern get
::attribute methodPattern get
::attribute objectScopeTemplate get
::attribute maxSecurityDisposition get
::attribute requiredSecurityConstraint get
::attribute sealed get
::method init
  expose grantId priority action classPattern methodPattern objectScopeTemplate maxSecurityDisposition requiredSecurityConstraint sealed
  use strict arg grantId,priority,action,classPattern,methodPattern,objectScopeTemplate="*",maxSecurityDisposition="ALLOW",requiredSecurityConstraint=""
  grantId = .RoleCanonical~exact(grantId)
  if \datatype(priority,"W") then raise syntax 88.900 array("Whole priority required")
  action = action~upper
  if action \== "ALLOW" & action \== "DENY" then raise syntax 88.900 array("Invalid role grant action")
  classPattern = .RoleCanonical~pattern(classPattern)
  methodPattern = .RoleCanonical~pattern(methodPattern)
  objectScopeTemplate = objectScopeTemplate~upper
  maxSecurityDisposition = maxSecurityDisposition~upper
  if .AccessPermissionsCanonical~securityDispositionRank(maxSecurityDisposition) == 99 then raise syntax 88.900 array("Invalid disposition")
  sealed = .false
::method seal
  expose sealed
  sealed = .true
  return self
::method applies
  expose classPattern methodPattern objectScopeTemplate
  use strict arg bindingScope, surface
  /* '*' selects only the binding's own scope, never all tenants. Templates
   * use the controlled binding value, never request attributes. */
  if objectScopeTemplate == "*" then expanded = bindingScope
  else do
    expanded = objectScopeTemplate
    parse var bindingScope scopeType ":" scopeValue
    if scopeType == "TENANT" & scopeValue \== "" then expanded = expanded~changeStr("{TENANT}",scopeValue)
    if scopeType == "COMPANY" & scopeValue \== "" then expanded = expanded~changeStr("{COMPANY}",scopeValue)
  end
  if expanded \== bindingScope | expanded \== surface~logicalScope then return .false
  return .RoleCanonical~matches(surface~className,classPattern) & .RoleCanonical~matches(surface~methodName,methodPattern)
::method canonicalText
  expose grantId priority action classPattern methodPattern objectScopeTemplate maxSecurityDisposition requiredSecurityConstraint sealed
  if \sealed then raise syntax 88.900 array("Grant unsealed")
  return .RoleCanonical~field("ID",grantId) || .RoleCanonical~field("PRIORITY",priority) || .RoleCanonical~field("ACTION",action) || .RoleCanonical~field("CLASS",classPattern) || .RoleCanonical~field("METHOD",methodPattern) || .RoleCanonical~field("SCOPE",objectScopeTemplate) || .RoleCanonical~field("DISPOSITION",maxSecurityDisposition) || .RoleCanonical~field("CONSTRAINT",requiredSecurityConstraint)

::class RoleDefinition public
::attribute roleId get
::attribute zoneCountries get
::attribute sealed get
::method init
  expose roleId version description grants sealed zoneCountries
  use strict arg roleId,version,description,zoneCountries=.nil
  roleId = .RoleCanonical~exact(roleId)
  grants = .directory~new
  sealed = .false
::method addGrant
  expose grants sealed
  use strict arg g
  if sealed | \g~sealed | grants~hasIndex(g~grantId) then raise syntax 88.900 array("Grant rejected")
  grants[g~grantId] = g
  return self
::method grants
  expose grants
  out = .array~new
  do id over .AccessPermissionsCanonical~sortedStrings(grants~allIndexes)
    out~append(grants[id])
  end
  return out
::method seal
  expose sealed
  sealed = .true
  return self
::method canonicalText
  expose roleId version description sealed zoneCountries
  if \sealed then raise syntax 88.900 array("Role unsealed")
  t = .RoleCanonical~field("ROLE",roleId) || .RoleCanonical~field("VERSION",version) || .RoleCanonical~field("DESCRIPTION",description)
  if zoneCountries \== .nil then t ||= .RoleCanonical~field("ZONE_COUNTRIES",zoneCountries)
  do g over self~grants
    t ||= .RoleCanonical~field("GRANT",g~canonicalText)
  end
  return t

::class RoleCatalogue public
::attribute familyId get
::attribute sealed get
::method init
  expose familyId version definitions sealed
  use strict arg familyId,version
  familyId = .RoleCanonical~exact(familyId)
  definitions = .directory~new
  sealed = .false
::method addRole
  expose definitions sealed
  use strict arg role
  if sealed | \role~sealed | definitions~hasIndex(role~roleId) then raise syntax 88.900 array("Role rejected")
  definitions[role~roleId] = role
  return self
::method role
  expose definitions sealed
  use strict arg id
  if \sealed then return .nil
  return definitions[id~upper]
::method seal
  expose sealed
  sealed = .true
  return self
::method canonicalText
  expose familyId version definitions sealed
  if \sealed then raise syntax 88.900 array("Catalogue unsealed")
  t = .RoleCanonical~field("FAMILY",familyId) || .RoleCanonical~field("VERSION",version)
  do id over .AccessPermissionsCanonical~sortedStrings(definitions~allIndexes)
    t ||= .RoleCanonical~field("ROLE",definitions[id]~canonicalText)
  end
  return t
::method semanticIdentity
  return self~canonicalText
::method identity
  return .RoleCanonical~hash(self~canonicalText)
::method sign
  use strict arg signer
  return signer~signArtifact("ROLE_CATALOGUE",self)

::class RoleBinding public
::attribute bindingId get
::attribute principalId get
::attribute roleId get
::attribute scope get
::attribute validFrom get
::attribute validUntil get
::attribute grantedBy get
::attribute zoneCountries get
::attribute sealed get
::method init
  expose bindingId principalId roleId scope validFrom validUntil grantedBy sealed zoneCountries
  use strict arg bindingId,principalId,roleId,scope,validFrom,validUntil,grantedBy,zoneCountries=.nil
  bindingId = .RoleCanonical~exact(bindingId)
  principalId = .RoleCanonical~exact(principalId)
  roleId = .RoleCanonical~exact(roleId)
  scope = .RoleCanonical~exact(scope)
  grantedBy = .RoleCanonical~exact(grantedBy)
  if \validFrom~isA(.DateTime) then raise syntax 88.900 array("validFrom required")
  if validUntil \== .nil then do
    if \validUntil~isA(.DateTime) then raise syntax 88.900 array("Invalid expiry")
    if validUntil <= validFrom then raise syntax 88.900 array("Invalid expiry")
  end
  sealed = .false
::method seal
  expose sealed
  sealed = .true
  return self
::method activeAt
  expose validFrom validUntil sealed
  use strict arg at
  if \sealed | at < validFrom then return .false
  if validUntil == .nil then return .true
  return at < validUntil
::method canonicalText
  expose bindingId principalId roleId scope validFrom validUntil grantedBy sealed zoneCountries
  if \sealed then raise syntax 88.900 array("Binding unsealed")
  content = .RoleCanonical~field("ID",bindingId) || .RoleCanonical~field("PRINCIPAL",principalId) || .RoleCanonical~field("ROLE",roleId) || .RoleCanonical~field("SCOPE",scope) || .RoleCanonical~field("FROM",validFrom) || .RoleCanonical~field("UNTIL",validUntil) || .RoleCanonical~field("BY",grantedBy)
  if zoneCountries \== .nil then content ||= .RoleCanonical~field("ZONE_COUNTRIES",zoneCountries)
  return content

/* Memory reference store. Deployment must supply durable single-authority
 * state (snapshot/restore and atomic epoch changes) to the same interface.
 * Reuse of revoked binding IDs is denied. No role data comes from a client.
 */
::class RoleBindingStore public
::method init
  expose bindings revoked epochs
  use strict arg snapshot = .nil
  bindings = .directory~new
  revoked = .directory~new
  epochs = .directory~new
  if snapshot == .nil then return
  /* Host-only restore: caller authenticates an atomic service snapshot.
   * Never accept snapshot data from a session or public transport. */
  if snapshot["SCHEMA"] \== "rasenfalcon.roles.snapshot/1" then raise syntax 88.900 array("Invalid snapshot schema")
  do rec over snapshot["BINDINGS"]
    until = .nil
    if rec["UNTIL"] \== "" then until = .DateTime~fromUtcIsoDate(rec["UNTIL"])
    countries = .nil
    if rec~hasIndex("ZONE_COUNTRIES") then countries=rec["ZONE_COUNTRIES"]
    b = .RoleBinding~new(rec["ID"],rec["PRINCIPAL"],rec["ROLE"],rec["SCOPE"],.DateTime~fromUtcIsoDate(rec["FROM"]),until,rec["BY"],countries)~seal
    if \self~bind(b) then raise syntax 88.900 array("Invalid snapshot binding")
    if rec["REVOKED_AT"] \== "" then do
      if \self~revoke(b~bindingId,.DateTime~fromUtcIsoDate(rec["REVOKED_AT"]),rec["REVOKED_BY"]) then raise syntax 88.900 array("Invalid snapshot revocation")
    end
  end
  restored = snapshot["EPOCHS"]
  do p over epochs~allIndexes
    if \restored~hasIndex(p) then raise syntax 88.900 array("Snapshot epoch missing")
    if \datatype(restored[p],"W") then raise syntax 88.900 array("Invalid snapshot epoch")
    if restored[p] < epochs[p] then raise syntax 88.900 array("Snapshot epoch regressed")
  end
  do p over restored~allIndexes
    if \datatype(restored[p],"W") then raise syntax 88.900 array("Invalid snapshot epoch")
    if restored[p] < 0 then raise syntax 88.900 array("Invalid snapshot epoch")
    epochs[p] = restored[p]
  end
::method snapshot
  expose bindings revoked epochs
  out = .directory~new
  out["SCHEMA"] = "rasenfalcon.roles.snapshot/1"
  records = .array~new
  do id over .AccessPermissionsCanonical~sortedStrings(bindings~allIndexes)
    b = bindings[id]
    rec = .directory~new
    rec["ID"] = b~bindingId
    rec["PRINCIPAL"] = b~principalId
    rec["ROLE"] = b~roleId
    rec["SCOPE"] = b~scope
    rec["FROM"] = b~validFrom~utcIsoDate
    rec["UNTIL"] = ""
    if b~validUntil \== .nil then rec["UNTIL"] = b~validUntil~utcIsoDate
    rec["BY"] = b~grantedBy
    if b~zoneCountries \== .nil then rec["ZONE_COUNTRIES"] = b~zoneCountries
    rec["REVOKED_AT"] = ""
    rec["REVOKED_BY"] = ""
    if revoked~hasIndex(id) then do
      rec["REVOKED_AT"] = revoked[id][1]~utcIsoDate
      rec["REVOKED_BY"] = revoked[id][2]
    end
    records~append(rec)
  end
  out["BINDINGS"] = records
  out["EPOCHS"] = epochs~copy
  return out
::method bind
  expose bindings
  use strict arg b
  if \b~sealed | bindings~hasIndex(b~bindingId) then return .false
  bindings[b~bindingId] = b
  self~advanceEpoch(b~principalId,"BIND")
  return .true
::method revoke
  expose bindings revoked
  use strict arg id,at,by
  id = id~upper
  if \at~isA(.DateTime) then return .false
  by = .RoleCanonical~exact(by)
  if \bindings~hasIndex(id) | revoked~hasIndex(id) then return .false
  revoked[id] = .array~of(at,by)
  self~advanceEpoch(bindings[id]~principalId,"REVOKE")
  return .true
::method inForce
  expose bindings revoked
  use strict arg principal,at
  principal = principal~upper
  out = .array~new
  do id over .AccessPermissionsCanonical~sortedStrings(bindings~allIndexes)
    b = bindings[id]
    if revoked~hasIndex(id) | b~principalId \== principal then iterate
    if b~activeAt(at) then out~append(b)
  end
  return out
::method epoch
  expose epochs
  use strict arg principal
  principal = principal~upper
  if \epochs~hasIndex(principal) then return 0
  return epochs[principal]
::method advanceEpoch
  expose epochs
  use strict arg principal,reason
  principal = principal~upper
  epochs[principal] = self~epoch(principal)+1
  return epochs[principal]

::class ScopeCeiling public
::attribute domainId get
::attribute sealed get
::method init
  expose domainId pairs sealed
  use strict arg domainId
  domainId = .RoleCanonical~exact(domainId)
  pairs = .array~new
  sealed = .false
::method allow
  expose pairs sealed
  use strict arg c,m
  if sealed then raise syntax 88.900 array("Ceiling sealed")
  pairs~append(.array~of(.RoleCanonical~pattern(c),.RoleCanonical~pattern(m)))
  return self
::method seal
  expose sealed
  sealed = .true
  return self
::method allows
  expose pairs sealed
  use strict arg c,m
  if \sealed then return .false
  do pair over pairs
    if .RoleCanonical~matches(c,pair[1]) & .RoleCanonical~matches(m,pair[2]) then return .true
  end
  return .false
::method identity
  expose domainId pairs sealed
  if \sealed then raise syntax 88.900 array("Ceiling unsealed")
  t = .RoleCanonical~field("DOMAIN",domainId)
  entries = .array~new
  do pair over pairs
    entries~append(.RoleCanonical~field("CLASS",pair[1]) || .RoleCanonical~field("METHOD",pair[2]))
  end
  do entry over .AccessPermissionsCanonical~sortedStrings(entries)
    t ||= .RoleCanonical~field("PAIR",entry)
  end
  return .RoleCanonical~hash(t)

/* Trusted dispatcher enumerates finite admitted methods using exact actual
 * AlchemyObjectId and explicit logical resource scope. This class conveys
 * metadata, not a reference to an object or authority. */
::class RoleSurface public
::attribute objectId get
::attribute className get
::attribute methodName get
::attribute logicalScope get
::method init
  expose objectId className methodName logicalScope
  use strict arg objectId,className,methodName,logicalScope
  objectId = .RoleCanonical~exact(objectId)
  className = .RoleCanonical~exact(className)
  methodName = .RoleCanonical~exact(methodName)
  logicalScope = .RoleCanonical~exact(logicalScope)
::method canonicalText
  expose objectId className methodName logicalScope
  return .RoleCanonical~field("OBJECT",objectId)||.RoleCanonical~field("CLASS",className)||.RoleCanonical~field("METHOD",methodName)||.RoleCanonical~field("SCOPE",logicalScope)

::class RoleCompilation public
::attribute policy get
::attribute policyIdentity get
::attribute catalogueIdentity get
::attribute ceilingIdentity get
::attribute epoch get
::attribute principalId get
::attribute domainId get
::method init
  expose policy policyIdentity catalogueIdentity ceilingIdentity epoch principalId domainId used dropped
  use strict arg policy,catalogueIdentity,ceilingIdentity,epoch,principalId,domainId,used,dropped
  policyIdentity = .RoleCanonical~hash(policy~canonicalText)
  used = used~copy
  dropped = dropped~copy
::method bindingsUsed
  expose used
  return used~copy
::method grantsDropped
  expose dropped
  return dropped~copy

::class RoleAuthority public
::method init
  expose catalogue store ceilings catalogueDigest ceilingDigests cache
  use strict arg catalogue,store,ceilingList
  if catalogue == .nil | \catalogue~sealed | store == .nil then raise syntax 88.900 array("Authority configuration incomplete")
  ceilings = .directory~new
  ceilingDigests = .directory~new
  catalogueDigest = catalogue~identity
  cache = .table~new
  do ceiling over ceilingList
    if \ceiling~sealed | ceilings~hasIndex(ceiling~domainId) then raise syntax 88.900 array("Invalid ceiling")
    ceilings[ceiling~domainId] = ceiling
    ceilingDigests[ceiling~domainId] = ceiling~identity
  end
::method epoch
  expose store
  use strict arg principal
  return store~epoch(principal)
::method compile
  expose catalogue store ceilings catalogueDigest ceilingDigests cache
  use strict arg principal,domainId,at,surfaces,zoneAdmission=.nil
  signal on any name failed
  if principal == .nil | \principal~sealed then return .AccessPermissionsResult~failure("ATTRIBUTED_PRINCIPAL_REQUIRED")
  subject = .RoleCanonical~exact(principal~principalId)
  domainId = .RoleCanonical~exact(domainId)
  ceiling = ceilings[domainId]
  if ceiling == .nil then return .AccessPermissionsResult~failure("DOMAIN_CEILING_REQUIRED")
  epoch = store~epoch(subject)
  currentBindings = store~inForce(subject,at)
  if store~epoch(subject) \== epoch then return .AccessPermissionsResult~failure("AUTHORITY_CHANGED")
  /* Bounded content-keyed cache. Every request still obtains live binding
   * validity and epoch. The exact active binding set AND finite actual
   * surface list are in the key: scheduled expiry, a new binding, a
   * revoked binding, object replacement, or a scope change cannot reuse
   * the old policy. Catalogue and ceilings are sealed at construction. */
  key = .RoleCanonical~field("PRINCIPAL",subject)||.RoleCanonical~field("DOMAIN",domainId)||.RoleCanonical~field("EPOCH",epoch)
  eligible = .directory~new
  do binding over currentBindings
    key ||= .RoleCanonical~field("BINDING",binding~canonicalText)
    role = catalogue~role(binding~roleId)
    allowedZone = .false
    if role \== .nil then do
      /* A zoned rule may NEVER fall back to unzoned compilation.
       * In zonal mode a legacy binding is not eligible for ALLOW.
       * Explicit DENYs remain effective regardless of zone eligibility. */
      if zoneAdmission == .nil then allowedZone = (role~zoneCountries == .nil & binding~zoneCountries == .nil)
      else if role~zoneCountries \== .nil & binding~zoneCountries \== .nil then allowedZone = (zoneAdmission~allowsBinding(binding,role) == .true)
    end
    eligible[binding~bindingId] = allowedZone
    key ||= .RoleCanonical~field("ZONE_ELIGIBLE",allowedZone)
  end
  surfaceTexts = .array~new
  do surface over surfaces
    surfaceTexts~append(surface~canonicalText)
  end
  do t over .AccessPermissionsCanonical~sortedStrings(surfaceTexts)
    key ||= .RoleCanonical~field("SURFACE",t)
  end
  if cache~hasIndex(key) then do
    if store~epoch(subject) \== epoch then return .AccessPermissionsResult~failure("AUTHORITY_CHANGED")
    return .AccessPermissionsResult~success(cache[key])
  end
  policy = .PermissionPolicy~new("ROLE:"domainId, catalogueDigest||":"||ceilingDigests[domainId]||":"||epoch, "DENY", .DateTime~fromUtcIsoDate("2000-01-01T00:00:00.000000Z"),.nil,"ROLE_AUTHORITY","SERVICE")
  used = .array~new
  dropped = .array~new
  do binding over currentBindings
    role = catalogue~role(binding~roleId)
    if role == .nil then do
      dropped~append(binding~bindingId||":UNKNOWN_ROLE")
      iterate
    end
    used~append(binding~bindingId)
    do grant over role~grants
      if grant~action == "ALLOW" & \eligible[binding~bindingId] then do
        dropped~append(binding~bindingId||":"||grant~grantId||":ZONE")
        iterate
      end
      matched = .false
      do surface over surfaces
        if \grant~applies(binding~scope,surface) then iterate
        if \ceiling~allows(surface~className,surface~methodName) then do
          dropped~append(binding~bindingId||":"||grant~grantId||":CEILING:"||surface~canonicalText)
          iterate
        end
        matched = .true
        rid = .RoleCanonical~hash(binding~canonicalText || grant~canonicalText || surface~canonicalText)
        if \policy~addRule(.PermissionRule~new(rid,grant~priority,grant~action,subject,surface~objectId,surface~className,surface~methodName,grant~maxSecurityDisposition,"*",grant~requiredSecurityConstraint)~seal) then return .AccessPermissionsResult~failure("DUPLICATE_COMPILED_RULE")
      end
      if \matched then dropped~append(binding~bindingId||":"||grant~grantId||":NO_MATCH")
    end
  end
  if store~epoch(subject) \== epoch then return .AccessPermissionsResult~failure("AUTHORITY_CHANGED")
  policy~seal
  compiled = .RoleCompilation~new(policy,catalogueDigest,ceilingDigests[domainId],epoch,subject,domainId,used,dropped)
  if cache~items >= 128 then cache~empty
  cache[key] = compiled
  return .AccessPermissionsResult~success(compiled)
failed:
  return .AccessPermissionsResult~failure("ROLE_COMPILATION_ERROR")
