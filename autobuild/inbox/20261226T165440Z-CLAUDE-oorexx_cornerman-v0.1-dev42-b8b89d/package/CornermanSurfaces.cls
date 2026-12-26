/* CornermanSurfaces.cls -- the only objects a front door can reach
 *
 *  Architecture: Tom Dyer (7 Dec 2026): method-by-method lock-down by the
 *                Security Manager; the only route is the approved route.
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Expectations: tests/secured/expected.txt (sealed, REQ-00008323)
 *  Source zone:  SURFACE (alchemy_secured_dispatch SourceAdmission)
 *
 *  Every business operation is a PROTECTED method. A call reaches one only
 *  from the session dispatcher's routine, whose Security Manager asks the
 *  compiled role policy for this principal, this object and this method.
 *  The bodies hold no authority checks: they validate nothing about who is
 *  calling, because nothing reaches them unless that was already decided.
 *  Sensitive user-channel methods consume their one-use capability first,
 *  before any effect (spec R6).
 *
 *  A surface is built for one account by the trusted factory, with that
 *  account's tenant as its scope. It holds the business service and the
 *  account; it never holds a credential.
 */

::requires "AlchemyObject.cls"
::requires "AlchemySecurity.cls"

::routine surfaceMetadata public
  use strict arg purpose
  d = .directory~new
  d["PURPOSE"] = purpose
  d["PACKAGE_VERSION"] = "oorexx_cornerman 0.1-dev17"
  d["AUTHORSHIP"] = .array~of("Architecture: Tom Dyer", "Code: Claude (Opus 5.5)")
  d["STANDARDS"] = .array~of("cornerman_frontend_roles_spec_v0.1")
  d["DESIGN_LIMITATIONS"] = .array~of("PROTECTED methods are checked only when called from code under a Security Manager; the gateway package is locked for that reason")
  return d

::routine projected public
  /* a result as plain data: the dispatcher hands only data back out */
  use strict arg r
  d = .directory~new
  d["ok"] = r~ok
  d["code"] = r~code
  d["detail"] = ""
  if r~detail \== .nil then d["detail"] = r~detail~string
  d["value"] = r~value
  return d

/* ------------------------------------------------------------------ */
::class CmTenantSurface public subclass AlchemyObject
/* module_version and module_lastChanged are class methods here: a constant
   is also a public instance method, which the surface registry refuses */
::method module_version class
  return "0.1-dev37"
::method module_lastChanged class
  return "2026-12-24"
::method init
  expose service account
  use strict arg sealer, capabilityAuthority, service, account
  self~init:super(surfaceMetadata("Cornerman tenant operations (the MCP tools)"), sealer, capabilityAuthority)

::method perform private
  /* values: the tool's fields in the server's order, then the caller */
  expose service account
  use strict arg operation, values
  fields = service~mcpFields(operation)
  args = .directory~new
  do i = 1 to fields~items
    if i > values~items then leave
    v = values[i]
    if v \== .nil then if v <> "" then args[fields[i]] = v
  end
  caller = ""
  if values~items > fields~items then caller = values[values~items]
  return projected(service~serveTenant(operation, args, account, caller))

::method HOLDCHECK protected
  return self~perform("SLEEPERHOLD.HOLD.CHECK", arg(1, "A"))
::method HOLDREFRAME protected
  return self~perform("SLEEPERHOLD.HOLD.REFRAME", arg(1, "A"))
::method SLOTSTORE protected
  return self~perform("SLEEPERHOLD.SLOT.STORE", arg(1, "A"))
::method SLOTSEARCH protected
  return self~perform("SLEEPERHOLD.SLOT.SEARCH", arg(1, "A"))
::method SLOTRECALL protected
  return self~perform("SLEEPERHOLD.SLOT.RECALL", arg(1, "A"))
::method OPINIONPREPARE protected
  return self~perform("SLEEPERHOLD.OPINION.PREPARE", arg(1, "A"))
::method OPINIONSEND protected
  return self~perform("SLEEPERHOLD.OPINION.SEND", arg(1, "A"))
::method OPINIONSTATUS protected
  return self~perform("SLEEPERHOLD.OPINION.STATUS", arg(1, "A"))
::method POLICYSTATEMENT protected
  return self~perform("SLEEPERHOLD.POLICY.STATEMENT", arg(1, "A"))
::method POLICYRECORD protected
  return self~perform("SLEEPERHOLD.POLICY.RECORD", arg(1, "A"))
::method FRONTEDOPEN protected
  return self~perform("SLEEPERHOLD.FRONTED.OPEN", arg(1, "A"))
::method FRONTEDFETCH protected
  return self~perform("SLEEPERHOLD.FRONTED.FETCH", arg(1, "A"))
::method FRONTEDRETURN protected
  return self~perform("SLEEPERHOLD.FRONTED.RETURN", arg(1, "A"))
::method FRONTEDRETAIN protected
  return self~perform("SLEEPERHOLD.FRONTED.RETAIN", arg(1, "A"))
::method FRONTEDSTATUS protected
  return self~perform("SLEEPERHOLD.FRONTED.STATUS", arg(1, "A"))
/* dev10: work routed to a competent service (SV02-SV15) */
::method SERVICEOPEN protected
  return self~perform("SLEEPERHOLD.SERVICE.OPEN", arg(1, "A"))
::method SERVICEROUTE protected
  return self~perform("SLEEPERHOLD.SERVICE.ROUTE", arg(1, "A"))
::method SERVICERUN protected
  return self~perform("SLEEPERHOLD.SERVICE.RUN", arg(1, "A"))
::method USAGESTATUS protected
  return self~perform("SLEEPERHOLD.USAGE.STATUS", arg(1, "A"))
::method SERVICESTATUS protected
  return self~perform("SLEEPERHOLD.SERVICE.STATUS", arg(1, "A"))

/* ------------------------------------------------------------------ */
::class CmUserSurface public subclass AlchemyObject
/* module_version and module_lastChanged are class methods here: a constant
   is also a public instance method, which the surface registry refuses */
::method module_version class
  return "0.1-dev41"
::method module_lastChanged class
  return "2026-12-25"
/* The user channel: what a person does on the Cornerman site and a model
   must never do for itself. Outside the MCP ceiling.                     */
::method PURPOSE class
  /* a class method, not a constant: a constant is also a public instance
     method, and the registry refuses any public method on a surface      */
  return "USER_CONFIRMED"
::method init
  expose service account capabilities
  use strict arg sealer, capabilityAuthority, service, account
  capabilities = capabilityAuthority
  self~init:super(surfaceMetadata("Cornerman user-channel operations"), sealer, capabilityAuthority)

::method consume private
  /* the one-use capability, spent before any effect */
  expose capabilities
  use strict arg capability, methodName
  if \capabilities~verify(capability, self~alchemyObjectId, methodName, self~class~PURPOSE, .true) then raise syntax 98.948 array("capability not accepted")
  return .true

::method OPINIONCONFIRM protected
  expose service account
  use strict arg quoteId, capability
  self~consume(capability, "OPINIONCONFIRM")
  return projected(service~userConfirmOpinion(account, quoteId))
::method POLICYACKNOWLEDGE protected
  expose service account
  use strict arg sha
  return projected(service~userAcknowledgePolicy(account, sha))
::method POLICYOVERRIDE protected
  expose service account
  use strict arg callRef, capability
  self~consume(capability, "POLICYOVERRIDE")
  return projected(service~userOverridePolicy(account, callRef))
::method FRONTEDUPLOADPAGE protected
  expose service account
  use strict arg jobId
  return projected(service~userFrontedUploadPage(account, jobId))
::method FRONTEDPREPARE protected
  /* dev7: the job only; the sheet came by an upload ticket (FS01) */
  expose service account
  use strict arg jobId
  return projected(service~userFrontedPrepare(account, jobId))
::method FRONTEDUPLOADTICKET protected
  expose service account
  use strict arg jobId, label
  return projected(service~userFrontedUploadTicket(account, jobId, label))
::method FRONTEDCONFIRM protected
  expose service account
  use strict arg jobId, columnRoles, retain
  return projected(service~userFrontedConfirm(account, jobId, columnRoles, retain))
::method FRONTEDDOWNLOADTICKET protected
  /* dev7: a one-use download ticket; the bytes leave by the route (FS07) */
  expose service account
  use strict arg jobId, capability
  self~consume(capability, "FRONTEDDOWNLOADTICKET")
  return projected(service~userFrontedDownloadTicket(account, jobId))
::method FRONTEDCONFIRMRETAIN protected
  expose service account
  use strict arg jobId
  return projected(service~userFrontedConfirmRetain(account, jobId))
::method ADMINTOTPBEGIN protected
  /* dev8 (AD04): the otpauth URI, shown once; sessionRef is the server's */
  expose service account
  use strict arg sessionRef
  return projected(service~userAdminTotpBegin(account))
::method ADMINTOTPCONFIRM protected
  expose service account
  use strict arg code
  return projected(service~userAdminTotpConfirm(account, code))
::method ADMINELEVATE protected
  /* dev8 (AD05): one accepted code elevates this web session */
  expose service account
  use strict arg code, sessionRef
  return projected(service~userAdminElevate(account, code, sessionRef))
::method SERVICEUPLOADTICKET protected
  /* dev10 (SV04): a one-use upload ticket for a service job's audio */
  expose service account
  use strict arg jobId, label
  return projected(service~userServiceUploadTicket(account, jobId, label))
::method SERVICECONFIRM protected
  /* dev10 (SV09): the person confirms the quote; a model never can */
  expose service account
  use strict arg jobId, quoteId, capability
  self~consume(capability, "SERVICECONFIRM")
  return projected(service~userServiceConfirm(account, jobId, quoteId))
::method KEYSLIST protected
  /* dev31 (KP02): which providers this person has a key for, and the caps; never a key */
  expose service account
  return projected(service~userKeys(account))
::method KEYSSTORE protected
  expose service account
  use strict arg provider, apiKey, perCallCap, dailyCap, capability
  self~consume(capability, "KEYSSTORE")
  return projected(service~userStoreKey(account, provider, apiKey, perCallCap, dailyCap))
::method KEYSREMOVE protected
  expose service account
  use strict arg provider, capability
  self~consume(capability, "KEYSREMOVE")
  return projected(service~userRemoveKey(account, provider))
::method KEYSLINK protected
  /* dev41 (LB04): the person starts to link their own account at a provider; the answer names the attempt */
  expose service account
  use strict arg provider, perCallCap, dailyCap, capability
  self~consume(capability, "KEYSLINK")
  return projected(service~userLink(account, provider, perCallCap, dailyCap))
::method KEYSUNLINK protected
  expose service account
  use strict arg provider, capability
  self~consume(capability, "KEYSUNLINK")
  return projected(service~userUnlink(account, provider))
::method PROGRAMSLIST protected
  /* dev34 (PK04): this person's keys for programs, never a key itself */
  expose service account
  return projected(service~userPrograms(account))
::method PROGRAMSCREATE protected
  expose service account
  use strict arg name, plugin, days, capability
  self~consume(capability, "PROGRAMSCREATE")
  return projected(service~userProgramCreate(account, name, plugin, days))
::method PROGRAMSREVOKE protected
  expose service account
  use strict arg id, capability
  self~consume(capability, "PROGRAMSREVOKE")
  return projected(service~userProgramRevoke(account, id))
::method APPROVALSVIEW protected
  /* dev40 (YN03): the plugins in which something may wait for this person */
  expose service account
  return projected(service~userApprovals(account))
::method CONNECTEDLIST protected
  /* dev37 (CP01): which programs may act for this person through MCP; never a token */
  expose service account
  return projected(service~userConnected(account))
::method QUESTIONSVIEW protected
  /* dev36 (QA15): the plugins that may ask an LLM, the caps, and what was asked; never a prompt or a reply */
  expose service account
  return projected(service~userQuestions(account))
::method QUESTIONSCAP protected
  expose service account
  use strict arg plugin, one, day, capability
  self~consume(capability, "QUESTIONSCAP")
  return projected(service~userQuestionsCap(account, plugin, one, day))
::method USAGEVIEW protected
  /* dev33 (AL16): this person's own usage */
  expose service account
  return projected(service~userUsage(account))
::method USAGECAP protected
  expose service account
  use strict arg extraWlu, capability
  self~consume(capability, "USAGECAP")
  return projected(service~userUsageCap(account, extraWlu))
::method OPINIONPENDING protected
  /* dev31 (KP06, KP08): this person's quotes, those that wait and the last ones */
  expose service account
  return projected(service~userQuotes(account))
::method OAUTHREVOKECLIENT protected
  expose service account
  use strict arg clientId, capability
  self~consume(capability, "OAUTHREVOKECLIENT")
  return projected(service~userRevokeClient(account, clientId))
