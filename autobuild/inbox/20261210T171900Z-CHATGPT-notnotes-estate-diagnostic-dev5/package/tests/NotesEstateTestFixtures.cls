/* Test-only trusted session/zone evidence. NO production credentials here. */
::class NotesTestIdentity public
::method init
  expose suspended
  suspended = .false
::method suspend
  expose suspended
  suspended = .true
::method resume
  expose suspended
  suspended = .false
::method resolve
  expose suspended
  use strict arg credential,domain
  say "DIAG AUTH_RESOLVE" domain
  if credential \== "alice" & credential \== "bob" then return .nil
  out = .Directory~new
  out["PRINCIPAL"] = credential~upper
  out["APPLICATION"] = domain
  attrs = .Directory~new
  attrs["ACCOUNT_STATE"] = "ACTIVE"
  if credential == "alice" & suspended then attrs["ACCOUNT_STATE"] = "SUSPENDED"
  out["ATTRIBUTES"] = attrs
  return out

::class NotesTestResolverFactory public
::method forPrincipal
  use strict arg principal,domain
  say "DIAG EFFECT_FACTORY" principal domain
  now = .DateTime~new
  snap = .SecuritySnapshot~new("SNAP",principal,now)~seal
  say "DIAG EFFECT_SNAPSHOT_OK"
  policy = .SecurityPolicyFramework~new("SECURITY","1",now - .TimeSpan~new(0,0,0,0,2),.nil,"SERVICE","SERVICE")~seal
  say "DIAG EFFECT_POLICY_OK"
  candidate = .NotesTestResolver~new(principal,snap,policy)
  say "DIAG EFFECT_RESOLVER_OK"
  return candidate

::class NotesTestResolver public
::method init
  expose principal snap policy
  use strict arg principal,snap,policy
::method assessmentFor
  expose principal snap policy
  use strict arg incoming,target,methodName,args,info
  say "DIAG EFFECT_ASSESS" methodName
  if incoming \== principal then return .SecurityResult~failure("SUBJECT_MISMATCH")
  action = .SecurityActionSurface~new("INVOKE",principal,"METHOD_INVOCATION",.DateTime~new,"NORMAL",methodName)
  action~putAttribute("OBJECT_ID",target~alchemyObjectId)
  action~putAttribute("METHOD",methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal,snap,policy)

::class NotesTestZoneRef public
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId,digest

::class NotesTestZoneAuthority public
::attribute zoneBook get
::method init
  expose zoneBook currentRoute
  zoneBook = .StorageZoneBook~new
  numeric digits 30
  expiry = .DateTime~new~ticks + 600
  do country over .Array~of("GB","US")
    do kind over .Array~of("NODE","ROUTE","PROVIDER","WORKSPACE","RECIPIENT")
      zoneBook~putEndpoint(.StorageZoneEndpoint~new(kind||":"||country,country,"test:"||kind||":"||country,expiry))
    end
  end
  zoneBook~putPolicy(.StorageZonePolicy~new("OBJ:GB",copies("a",64),"GB","test:document"))
  currentRoute = "GB"
::method route
  expose currentRoute
  use strict arg currentRoute
::method contextFor
  expose currentRoute
  use strict arg credential,principal,domain,door,action,target,methodName,args
  say "DIAG ZONE_CONTEXT" action methodName
  now = .DateTime~new
  e = .Directory~new
  e["VERIFIED"] = .true
  e["FROM"] = now - .TimeSpan~new(0,0,0,5)
  e["UNTIL"] = now + .TimeSpan~new(0,0,0,5)
  e["PRINCIPAL"] = principal
  e["DOMAIN"] = domain
  e["FRONT_DOOR"] = door
  e["ACTION"] = action
  e["OBJECT_ID"] = target~alchemyObjectId
  e["METHOD"] = methodName
  e["REVISION"] = "1"
  e["WORKGROUP"] = "WORKGROUP:NOTNOTES"
  e["PROFILE"] = "PROFILE:UK1"
  r = currentRoute
  ingress = "RECIPIENT:" || r
  execution = "NODE:" || r
  e["INGRESS_ENDPOINT"] = ingress
  e["EXECUTION_ENDPOINT"] = execution
  e["INGRESS_FOOTPRINT"] = .Array~of(ingress)
  e["EXECUTION_FOOTPRINT"] = .Array~of(execution,"PROVIDER:"||r,"WORKSPACE:"||r)
  e["FORWARD_ROUTE"] = .Array~of(ingress,"ROUTE:"||r,execution)
  e["REVERSE_ROUTE"] = .Array~of(execution,"ROUTE:"||r,ingress)
  data = .Directory~new
  data["REF"] = .NotesTestZoneRef~new("OBJ:GB",copies("a",64))
  data["SOURCE_ENDPOINT"] = "NODE:GB"
  data["SOURCE_FOOTPRINT"] = .Array~of("NODE:GB","PROVIDER:GB","WORKSPACE:GB")
  if execution == "NODE:GB" then do
    data["FORWARD_ROUTE"] = .Array~of("NODE:GB")
    data["REVERSE_ROUTE"] = .Array~of("NODE:GB")
  end
  else do
    data["FORWARD_ROUTE"] = .Array~of("NODE:GB","ROUTE:GB",execution)
    data["REVERSE_ROUTE"] = .Array~of(execution,"ROUTE:GB","NODE:GB")
  end
  e["DATA"] = .Array~of(data)
  return e
::requires "StorageZoning.cls"
