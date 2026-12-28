/* CapabilityGate.cls -- can this server take this request, before it is sent?
 *
 *  Architecture: Tom Dyer (SLAM computes, never guesses; a fact that is not
 *                shown is not a yes; Cornerman's BYOK keys and sovereign
 *                zone, where "can't tell means sovereign")
 *  Gate idea and failure map: Gemini (models, endpoints and capabilities
 *                gated separately; 400/401/403/404/429 as distinct states;
 *                cached probes with negative caching)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  CapabilityManifest  gate_manifest.src: model facts from each model's card,
 *                      server facts laid over them (served window, media per
 *                      prompt, region, cost), and zones.
 *  CapabilityGate      check(needs, target, tenant, probes): one outcome for
 *                      one server, with every reason found, not just the first.
 *  GateTenant          what the caller holds: provider keys, zone, preview
 *                      opt-in, billing rule (Cornerman's tenant).
 *  FailureClassifier   an HTTP answer from a provider -> a gate state, a
 *                      reason, how long to believe it, and what to do.
 *  ProbeCache          the latest probe per server, believed for its TTL;
 *                      401/403/404 are believed until the next probe.
 *
 *  States, most severe first:
 *    ENDPOINT_UNAVAILABLE  retired, wrong route, not enabled, down
 *    MISSING_KEY           the tenant holds no key for this provider
 *    MISSING_SCOPE_OR_PERM a probe said 401 or 403
 *    RESIDENCY             the server is not shown to run in the tenant's zone
 *    NEEDS_OPT_IN          preview, beta or alpha without the tenant's opt-in
 *    QUOTA_LIMITED         a probe said 429
 *    UNSUPPORTED_CAPABILITY  the model or server cannot take what is asked
 *    CONTEXT_TOO_LARGE     input plus output over the served window
 *    NOT_SHOWN             the manifest does not show the fact needed
 *    NEEDS_CONFIRMATION    billed, and the tenant confirms billed calls
 *    ALLOWED
 */

::class CapabilityManifest public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute models get
::attribute deploys get
::attribute zones get
::attribute file get

::method init
  expose models deploys zones file
  use strict arg file
  models = .directory~new; deploys = .directory~new; zones = .directory~new
  s = .stream~new(file)
  if s~open("read") \= "READY:" then raise syntax 93.900 array("cannot read" file)
  do while s~lines > 0
    line = s~linein~strip
    if line == "" then iterate
    if line~left(1) == "#" then iterate
    parse var line kind name rest
    d = .directory~new
    d["name"] = name~lower
    do w over rest~space~makeArray(" ")
      parse var w k "=" v
      d[k~lower] = v
    end
    select
      when kind == "model" then models[name~lower] = d
      when kind == "deploy" then deploys[name~lower] = d
      when kind == "zone" then zones[name~lower] = d
      otherwise raise syntax 93.900 array("bad manifest line:" line)
    end
  end
  s~close

::method deploy
  expose deploys
  use strict arg name
  return deploys[name~string~lower]

/* a server's facts: its model's card facts with the server's own settings
   laid over them. model_context keeps the model's window. .nil: no server */
::method facts
  expose models deploys
  use strict arg name
  dep = deploys[name~string~lower]
  if dep == .nil then return .nil
  f = .directory~new
  mname = ""
  if dep~hasIndex("model") then mname = dep["model"]~lower
  m = .nil
  if mname \== "" then m = models[mname]
  if m == .nil then f["model_missing"] = mname
  else do
    do k over m~allIndexes
      f[k] = m[k]
    end
    if m~hasIndex("context") then f["model_context"] = m["context"]
  end
  do k over dep~allIndexes
    f[k] = dep[k]
  end
  f["model"] = mname
  return f

/* is a region in a zone? An unknown or missing region is not. */
::method inZone
  expose zones
  use strict arg zone, region
  z = zones[zone~string~lower]
  if z == .nil then return .false
  r = region~string~lower
  if r == "" | r == "unknown" then return .false
  if \z~hasIndex("regions") then return .false
  do p over z["regions"]~makeArray(",")
    if r == p then return .true
    if r~left(p~length + 1) == p || "-" then return .true
  end
  return .false


::class GateTenant public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute keys get
::attribute zone get
::attribute preview get
::attribute billed get
::attribute confirmed get

/* d: a Directory (the state's tenant object): keys (list or words),
   zone, preview (yes), billed (confirm|yes|no), confirmed (yes) */
::method init
  expose keys zone preview billed confirmed
  use strict arg d
  keys = .GateTenant~words(d~at("keys"))
  zone = .GateTenant~one(d~at("zone"))
  preview = .GateTenant~one(d~at("preview")) == "yes"
  billed = .GateTenant~one(d~at("billed"))
  confirmed = .GateTenant~one(d~at("confirmed")) == "yes"

::method hasKey
  expose keys
  use strict arg provider
  return wordpos(provider~string~lower, keys) > 0

::method words class
  use strict arg v
  if v == .nil then return ""
  if v~isA(.Array) then return v~makeString("L", " ")~lower~translate(" ", ",")~space
  return v~string~lower~translate(" ", ",")~space

::method one class
  use strict arg v
  if v == .nil then return ""
  if v~isA(.String) then return v~strip~lower
  if v == .true then return "yes"
  if v == .false then return "no"
  return v~string~strip~lower


::class FailureClassifier public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"

/* status: the HTTP status (0 for no answer: DNS, TLS, proxy, timeout).
   Answers a Directory: state, reason, ttl (seconds; -1 until the next
   probe), action. */
::method classify
  use strict arg provider, status, body = ""
  p = provider~string~lower
  b = body~string~lower
  d = .directory~new
  select
    when status = 200 then call set d, "ALLOWED", "answered 200", 600, ""
    when status = 202 & p == "xai" then call set d, "ALLOWED", "202: deferred job pending; poll its status route", 600, "poll"
    when status = 400 & (b~pos("anthropic-beta") > 0 | b~pos("beta") > 0) then call set d, "UNSUPPORTED_CAPABILITY", "400: a beta flag was refused", -1, "strip the beta header and retry"
    when status = 400 then call set d, "UNSUPPORTED_CAPABILITY", "400: a parameter is not supported", -1, "drop the parameter or pick another model"
    when status = 401 then call set d, "MISSING_SCOPE_OR_PERM", "401: key missing, bad, or in the wrong header", -1, "check the key and its header"
    when status = 403 & (b~pos("service_disabled") > 0 | b~pos("has not been used") > 0 | b~pos("is disabled") > 0) then call set d, "ENDPOINT_UNAVAILABLE", "403: the API is not enabled for this project", -1, "enable the API"
    when status = 403 & b~pos("billing") > 0 then call set d, "QUOTA_LIMITED", "403: billing or tier does not allow this", -1, "check billing and tier"
    when status = 403 then call set d, "MISSING_SCOPE_OR_PERM", "403: policy, scope or permission refused", -1, "check scopes, roles and org policy"
    when status = 404 then call set d, "ENDPOINT_UNAVAILABLE", "404: no such model, version or route", -1, "check the model id and the route"
    when status = 413 then call set d, "CONTEXT_TOO_LARGE", "413: request too large", -1, "shorten the request"
    when status = 429 then call set d, "QUOTA_LIMITED", "429: rate or quota limit", 60, "wait, or fall back"
    when status >= 500 & status <= 599 then call set d, "ENDPOINT_UNAVAILABLE", status": server error (transient)", 30, "retry later, or fall back"
    when status = 0 then call set d, "ENDPOINT_UNAVAILABLE", "no answer: DNS, TLS, proxy or timeout (transient)", 30, "retry later, or fall back"
    otherwise call set d, "ENDPOINT_UNAVAILABLE", status": not understood", 30, "look at the answer"
  end
  return d

set: procedure
  use arg d, state, reason, ttl, action
  d["state"] = state; d["reason"] = reason; d["ttl"] = ttl; d["action"] = action
  return


::class ProbeCache public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute entries get

::method init
  expose entries classifier
  entries = .directory~new
  classifier = .FailureClassifier~new

/* age: seconds since the probe was made */
::method record
  expose entries classifier
  use strict arg deploy, provider, status, body = "", age = 0
  d = classifier~classify(provider, status, body)
  d["age"] = age
  d["status"] = status
  entries[deploy~string~lower] = d
  return d

/* the probe still believed for this server, or .nil */
::method fresh
  expose entries
  use strict arg deploy
  d = entries[deploy~string~lower]
  if d == .nil then return .nil
  if d["ttl"] = -1 then return d
  if d["age"] < d["ttl"] then return d
  return .nil

/* probes: an Array of Directories (deploy, provider, status, body, age) */
::method fromArray class
  use strict arg probes
  c = self~new
  if probes == .nil then return c
  if \probes~isA(.Array) then return c
  do p over probes
    if \p~isA(.Directory) then iterate
    body = ""; age = 0; prov = ""
    if p~hasIndex("body") then body = p["body"]
    if p~hasIndex("age") then age = p["age"]
    if p~hasIndex("provider") then prov = p["provider"]
    c~record(p~at("deploy")~string, prov, p~at("status"), body, age)
  end
  return c


::class CapabilityGate public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute manifest get

::method init
  expose manifest
  use strict arg manifest

::method order class
  return "ENDPOINT_UNAVAILABLE MISSING_KEY MISSING_SCOPE_OR_PERM RESIDENCY NEEDS_OPT_IN QUOTA_LIMITED UNSUPPORTED_CAPABILITY CONTEXT_TOO_LARGE NOT_SHOWN NEEDS_CONFIRMATION"

/* needs: Directory from RequestNeeds. target: "server [thinking]".
   Answers a Directory: state, reasons (Array of "STATE: why"), deploy,
   cost, thinking. */
::method check
  expose manifest
  use strict arg needs, target, tenant = .nil, probes = .nil
  parse value target~string~lower with dname mode .
  out = .directory~new
  reasons = .array~new
  out["deploy"] = dname; out["reasons"] = reasons; out["cost"] = 999999
  out["thinking"] = (mode == "thinking")
  f = manifest~facts(dname)
  if f == .nil then do
    reasons~append("NOT_SHOWN: no server" dname "in the manifest")
    out["state"] = "NOT_SHOWN"
    return out
  end
  if f~hasIndex("cost") then out["cost"] = f["cost"]
  if f~hasIndex("model_missing") then reasons~append("NOT_SHOWN: model" f["model_missing"] "has no card facts")
  provider = f~at("provider")
  if provider == .nil then provider = ""

  /* lifecycle and stability */
  life = self~fact(f, "lifecycle")
  if life == "retired" then reasons~append("ENDPOINT_UNAVAILABLE: model" f["model"] "is retired")
  if life == "deprecated" then out["warning"] = "model" f["model"] "is deprecated"
  stab = self~fact(f, "stability")
  if wordpos(stab, "preview beta alpha experimental") > 0 then do
    optIn = .false
    if tenant \== .nil then optIn = tenant~preview
    if \optIn then reasons~append("NEEDS_OPT_IN:" f["model"] "is" stab "and the tenant has not opted in")
  end

  /* the tenant: its keys and its zone (Cornerman) */
  if tenant \== .nil then do
    if \tenant~hasKey(provider) then reasons~append("MISSING_KEY: the tenant holds no" provider "key")
    if tenant~zone \== "" then do
      region = self~fact(f, "region")
      if \manifest~inZone(tenant~zone, region) then do
        if region == "" | region == "unknown" then reasons~append("RESIDENCY: region not shown; can't tell means sovereign (zone" tenant~zone || ")")
        else reasons~append("RESIDENCY: region" region "is outside zone" tenant~zone)
      end
    end
    if self~fact(f, "billed") == "yes" & tenant~billed == "confirm" & \tenant~confirmed then -
      reasons~append("NEEDS_CONFIRMATION: billed call; the user has not confirmed it")
  end

  /* the latest probe still believed */
  if probes \== .nil then do
    p = probes~fresh(dname)
    if p \== .nil then if p["state"] \== "ALLOWED" then reasons~append(p["state"] || ":" p["reason"] "(" || p["action"] || ")")
  end

  /* what the request brings in */
  ins = self~fact(f, "in")~translate(" ", ",")
  do m over needs["in"]~makeArray(" ")
    if ins == "" then reasons~append("NOT_SHOWN: the card does not show what" f["model"] "takes in")
    else if wordpos(m, ins) = 0 then reasons~append("UNSUPPORTED_CAPABILITY:" f["model"] "does not take" m "(takes" ins || ")")
  end
  self~perPrompt(f, needs, "images", "image", reasons)
  self~perPrompt(f, needs, "videos", "video", reasons)
  if needs["video_seconds"] > 0 & f~hasIndex("video_seconds") then if needs["video_seconds"] > f["video_seconds"] then -
    reasons~append("UNSUPPORTED_CAPABILITY: video of" needs["video_seconds"] "s; the model takes up to" f["video_seconds"] "s")

  /* what the request asks the model to do */
  if needs["tools"] then self~yesFact(f, "tools", "tool calling", reasons)
  if needs["structured"] then self~yesFact(f, "structured", "structured output", reasons)
  if needs["live"] then do
    if self~fact(f, "search") \== "yes" then reasons~append("UNSUPPORTED_CAPABILITY: the request needs live data; server" dname "has no search or grounding")
  end
  if mode == "thinking" then do
    r = self~fact(f, "reasoning")
    if r == "" then reasons~append("NOT_SHOWN: the card does not show a thinking mode for" f["model"])
    else if wordpos(r, "switch always yes") = 0 then reasons~append("UNSUPPORTED_CAPABILITY:" f["model"] "has no thinking mode")
  end

  /* the served window */
  total = needs["in_tokens"] + needs["out_tokens"]
  ctx = self~fact(f, "context")
  if ctx == "" then reasons~append("NOT_SHOWN: no context window shown for" dname)
  else if total > ctx then do
    why = "CONTEXT_TOO_LARGE: about" needs["in_tokens"] "tokens in +" needs["out_tokens"] "out >" ctx "served"
    if f~hasIndex("model_context") then if f["model_context"] > ctx then why = why "(the model takes" f["model_context"] || "; this server serves less)"
    reasons~append(why)
  end

  /* the most the model writes in one answer */
  mo = self~fact(f, "max_out")
  if mo \== "" then if needs["out_tokens"] > mo then -
    reasons~append("CONTEXT_TOO_LARGE: asks up to" needs["out_tokens"] "tokens out;" f["model"] "writes at most" mo)

  out["state"] = "ALLOWED"
  do s over .CapabilityGate~order~makeArray(" ")
    do r over reasons
      if r~left(s~length + 1) == s || ":" then do
        out["state"] = s
        return out
      end
    end
  end
  return out

/* a fact as lower-case text, "" if not shown */
::method fact
  use strict arg f, key
  if \f~hasIndex(key) then return ""
  return f[key]~string~lower

::method yesFact
  use strict arg f, key, what, reasons
  v = self~fact(f, key)
  if v == "yes" then return
  if v == "" then reasons~append("NOT_SHOWN: the card does not show" what "for" f["model"])
  else reasons~append("UNSUPPORTED_CAPABILITY:" f["model"] "has no" what)

::method perPrompt
  use strict arg f, needs, key, what, reasons
  n = needs[key]
  if n = 0 then return
  if \f~hasIndex(key) then return
  if n > f[key] then reasons~append("UNSUPPORTED_CAPABILITY: server" f["name"] "takes" f[key] what || "(s) a prompt; the request has" n)
