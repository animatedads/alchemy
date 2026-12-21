/* CmTeachSurface.cls -- Cornerman Teach as a Cornerman plugin: the one surface class the plugin contract asks for.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 21 Dec 2026. Package oorexx_cornerman_teach v0.1-dev2.
 * Contract: sphere cornerman-plugins, DESIGN.md v0.1 (seal list 39414ec1...ce67). Manifest: cornerman.plugin.json.
 * Expectations TP01-TP12 (REQ-00013643). Review of the contract against Teach: REQ-00013641 (G1-G4).
 *
 * Every business operation is a PROTECTED method taking the CmPluginContext the core builds per call (2.5), then
 * the call's arguments. The methods decide nothing themselves: they pass to CmTeachStore, CmTeachMcp and
 * CmTeachHttp, whose rules are unchanged from dev1, and shape the answers to the contract.
 *
 * INTERIM until the contract answers REQ-00013641 (marked so in the manifest and tested, TP11):
 *  G1  the device and pairing-code index stays in Teach's own store (root), because a DEVICE door and the pair
 *      door arrive before the tenant is known;
 *  G2  the master wrapping key stays in Teach's own store;
 *  G3  no scrub on arrival: seals record SCRUB=NOT_WIRED;
 *  G4  an agent's scope (kinds, sites, hosts) comes from context~settings("scope") if the core gives it, else
 *      the widest; the agent's label is the context's client.                                              */

::options digits 20

::class CmTeachSurface public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-21"
::constant PLUGIN "teach@0.1"
::constant CODES "INVALID_ARGUMENT NOT_ENTITLED NOT_ENABLED REFUSED_SCOPE REFUSED_ZONE NEEDS_WEB CONFLICT NOT_FOUND RATE_LIMITED PLUGIN_UNAVAILABLE SUSPENDED INTERRUPTED INTERNAL"

::attribute store get
::attribute mcp get
::attribute http get

::method init
  expose store mcp http
  /* root: Teach's store folder (G1/G2 interim); policyBook: the core's ShPolicyBook; logger: the core's
     oorexx_logging logger "cornerman.teach" (anything answering info(text)); the store's own lines go to it */
  use strict arg root, policyBook = .nil, logger = .nil
  log = .nil
  if logger \== .nil then log = .CmTeachLoggerAdapter~new(logger)
  store = .CmTeachStore~new(root, policyBook, log)
  mcp = .CmTeachMcp~new(store)
  http = .CmTeachHttp~new(store)

/* ---------------- tools (MCP) ---------------- */
::method toolFor protected
  use strict arg ctx, args
  return self~tool(ctx, "teach.for", args)

::method toolLesson protected
  use strict arg ctx, args
  return self~tool(ctx, "teach.lesson", args)

::method toolInterests protected
  use strict arg ctx, args
  return self~tool(ctx, "teach.interests", args)

::method toolReport protected
  use strict arg ctx, args
  return self~tool(ctx, "teach.report", args)

::method toolPropose protected
  use strict arg ctx, args
  return self~tool(ctx, "teach.propose", args)

/* ---------------- doors (DEVICE: the core checked route, size and rate; Teach verifies the token) ---------------- */
::method doorPair protected
  use strict arg ctx, authorization, body
  return self~door(ctx, "/teach/pair", authorization, body)

::method doorSync protected
  use strict arg ctx, authorization, body
  return self~door(ctx, "/teach/sync", authorization, body)

::method doorErase protected
  use strict arg ctx, authorization, body
  return self~door(ctx, "/teach/erase", authorization, body)

/* ---------------- actions (web session; the shell supplies tickets) ---------------- */
::method actionIssueCode protected
  /* ticket: pairing a device needs the user's own hand (contract 2.2) */
  use strict arg ctx, args
  r = self~store~issueCode(ctx~account, self~arg(args, "profile", "personal"))
  return self~result(ctx, r)

::method actionRevokeDevice protected
  use strict arg ctx, args
  return self~result(ctx, self~store~revoke(ctx~account, self~arg(args, "deviceId", "")))

::method actionIssueAgentToken protected
  /* INTERIM (G4): Teach's own agent tokens, until per-client scope comes from the core */
  use strict arg ctx, args
  t = self~store~issueAgentToken(ctx~account, self~arg(args, "kinds", "BROWSER TERMINAL"), self~arg(args, "sites", "*"), self~arg(args, "hosts", "*"), self~arg(args, "label", ""))
  d = .Directory~new
  d["status"] = "ISSUED"
  d["token"] = t
  return d

::method actionSealProposal protected
  /* ticket: the user's seal makes a model's proposal a lesson (TT07) */
  use strict arg ctx, args
  return self~result(ctx, self~store~sealProposal(ctx~account, self~arg(args, "id", "")))

/* ---------------- view models for the Console panels (READ) ---------------- */
::method viewDevices protected
  use strict arg ctx, args
  out = .Array~new
  do dev over self~store~devicesOf(ctx~account)
    o = .Directory~new
    do k over .array~of("deviceId", "name", "profile", "pairedAt", "revoked")
      if dev~hasIndex(k) then o[k] = dev[k]
    end
    out~append(o)
  end
  d = .Directory~new
  d["devices"] = out
  return d

::method viewProposals protected
  use strict arg ctx, args
  d = .Directory~new
  d["proposals"] = self~store~proposals(ctx~account)
  return d

/* ---------------- data (5.4, PL15) ---------------- */
::method export protected
  use strict arg ctx
  ctx~log~info("export for tenant" ctx~tenant)
  return self~store~exportTenant(ctx~account)

::method erase protected
  use strict arg ctx
  n = self~store~eraseTenant(ctx~account)
  ctx~log~info("erase for tenant" ctx~tenant || ":" n "files")
  return n

/* ---------------- shaping ---------------- */
::method tool private
  use strict arg ctx, name, args
  agent = self~callerScope(ctx)
  r = self~mcp~callAs(agent, name, args)
  if r["status"] == "ERROR" then do
    ctx~log~info(name "refused:" r["error"])
    return self~error(ctx, self~codeFor(r["error"]), r["detail"])
  end
  ctx~log~info(name "answered for client" ctx~client)
  return r

::method door private
  use strict arg ctx, path, authorization, body
  a = self~http~handle("POST", path, authorization, body)
  ctx~log~info(path "answered HTTP" a[1])
  return a

::method callerScope private
  /* G4 interim: the core's per-client settings when present, else the widest scope */
  use strict arg ctx
  a = .Directory~new
  a["account"] = ctx~account~strip~lower
  a["kinds"] = "BROWSER TERMINAL"
  a["sites"] = "*"
  a["hosts"] = "*"
  a["label"] = ctx~client
  s = ctx~settings("scope")
  if s \== .nil then do
    if s~hasIndex("kinds") then a["kinds"] = s["kinds"]~upper~space
    if s~hasIndex("sites") then a["sites"] = s["sites"]~lower~space
    if s~hasIndex("hosts") then a["hosts"] = s["hosts"]~space
  end
  return a

::method codeFor private
  /* Teach's own error names onto the core's fixed list (contract 6.3); never a code outside it */
  use strict arg teachCode
  select
    when teachCode == "BAD_ARGUMENTS" then return "INVALID_ARGUMENT"
    when teachCode == "NO_SUCH_TOOL" then return "INVALID_ARGUMENT"
    when teachCode == "OUT_OF_SCOPE" then return "REFUSED_SCOPE"
    when teachCode == "NOT_FOUND" then return "NOT_FOUND"
    otherwise return "INTERNAL"
  end

::method error private
  use strict arg ctx, code, detail
  if wordpos(code, self~CODES) = 0 then code = "INTERNAL"
  e = .Directory~new
  e["code"] = code
  e["plugin"] = self~PLUGIN
  e["retryable"] = .CmTeachJson~FALSE
  e["detail"] = detail
  e["requestId"] = ctx~requestId
  d = .Directory~new
  d["error"] = e
  return d

::method result private
  /* a store answer: REFUSED becomes an error body with Teach's reason as detail */
  use strict arg ctx, r
  if r["status"] \== "REFUSED" then return r
  reason = .CmTeachJson~text(.CmTeachJson~get(r, "reason"))
  select
    when wordpos(reason, "NO_SUCH_DEVICE NO_SUCH_LESSON") > 0 then code = "NOT_FOUND"
    when wordpos(reason, "NOT_PROPOSED") > 0 then code = "CONFLICT"
    when wordpos(reason, "BAD_PROFILE") > 0 then code = "INVALID_ARGUMENT"
    otherwise code = "INTERNAL"
  end
  return self~error(ctx, code, reason)

::method arg private
  use strict arg args, k, default
  if args == .nil then return default
  if \args~isA(.Directory) then return default
  if \args~hasIndex(k) then return default
  return .CmTeachJson~text(args[k])

/* ------------------------------------------------------------------ */
::class CmTeachLoggerAdapter public
/* the store's note(text) calls log~info(receiver, method, text); the core's logger takes info(text) */
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-21"
::method init
  expose logger
  use strict arg logger
::method info
  expose logger
  use strict arg receiver, methodName, text
  logger~info(text)
  return .true
::method warn
  expose logger
  use strict arg receiver, methodName, text
  logger~warn(text)
  return .true

::requires "CmTeachMcp.cls"
