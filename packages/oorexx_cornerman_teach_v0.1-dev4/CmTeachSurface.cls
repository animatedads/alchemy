/* CmTeachSurface.cls -- Cornerman Teach as a Cornerman plugin: its surface for the real core (Cornerman v0.1-dev23).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 21 Dec 2026; dev4 meters Claude (Opus 5.6), 23 Dec 2026.
 * Package oorexx_cornerman_teach v0.1-dev4.
 * Core: packages/oorexx_cornerman_v0.1-dev23, CornermanPlugins.cls (CmPluginSurface, CmPluginContext), by the
 * Cornerman chat (lane sleeper-hold). Expectations TC01-TC10 (REQ-00013731).
 *
 * Each tool is a PROTECTED method. The core has already checked OAuth, role, scope, visibility and the tool's
 * input schema; the method takes its arguments and the call's context from the core, builds a Teach store over
 * the context's stores for this tenant, and passes to CmTeachMcp, whose rules are unchanged since dev1.
 *
 * Core dev23 carries scalar arguments only, so teach.report's results and teach.propose's draft arrive as one
 * JSON text field each (TC07). It does not wire doors or actions: the four actions answer PLUGIN_UNAVAILABLE
 * here and are answered NEEDS_WEB by the core when named through MCP; pair, sync and erase have no HTTP route
 * under the core until its INDEXED doors exist (plugin design 2.10, G1). A client's scope (kinds, sites, hosts)
 * is the widest until the core's clientSettings exist (G4).                                                */
::options digits 20

::requires "CornermanPlugins.cls"
::requires "CmTeachMcp.cls"

::class CmTeachSurface public subclass CmPluginSurface
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-23"

::method toolFor protected
  v = arg(1, "A")
  return self~run("teach.for", v, self~toolArgs("teach.for", v))

::method toolLesson protected
  v = arg(1, "A")
  return self~run("teach.lesson", v, self~toolArgs("teach.lesson", v))

::method toolInterests protected
  v = arg(1, "A")
  return self~run("teach.interests", v, self~toolArgs("teach.interests", v))

::method toolReport protected
  /* results: JSON text of [{"step": n, "result": "PASS"|"FAIL"|"NOT_FOUND"}, ...] */
  v = arg(1, "A")
  a = self~toolArgs("teach.report", v)
  results = self~jsonField(a, "results")
  if results == .nil then return self~failed("INVALID_ARGUMENT", "results must be JSON text: a list of {step, result}")
  if \results~isA(.Array) then return self~failed("INVALID_ARGUMENT", "results must be a JSON list")
  a["results"] = results
  return self~run("teach.report", v, a)

::method toolPropose protected
  /* draft: JSON text of a lesson {kind, title, whatThisDoes, steps} */
  v = arg(1, "A")
  a = self~toolArgs("teach.propose", v)
  draft = self~jsonField(a, "draft")
  if draft == .nil then return self~failed("INVALID_ARGUMENT", "draft must be JSON text: a lesson object")
  if \draft~isA(.Directory) then return self~failed("INVALID_ARGUMENT", "draft must be a JSON object")
  a["draft"] = draft
  return self~run("teach.propose", v, a)

/* actions: recorded in the manifest; core dev23 does not call them (it answers NEEDS_WEB for a ticketed one) */
::method actionIssueCode protected
  return self~failed("PLUGIN_UNAVAILABLE", "pairing needs the core's INDEXED doors, which core dev23 does not have")

::method actionRevokeDevice protected
  return self~failed("PLUGIN_UNAVAILABLE", "devices need the core's INDEXED doors, which core dev23 does not have")

::method actionSealProposal protected
  return self~failed("PLUGIN_UNAVAILABLE", "actions are not wired in core dev23")

::method run private
  use strict arg tool, values, args
  ctx = self~context(values)
  st = .CmTeachStore~overSpace(.CmTeachCtxSpace~new(ctx))
  agent = .Directory~new
  agent["account"] = ctx~account
  agent["kinds"] = "BROWSER TERMINAL"
  agent["sites"] = "*"
  agent["hosts"] = "*"
  agent["label"] = "client of" ctx~tenant
  clean = .Directory~new
  do k over args~allIndexes
    clean[k] = args[k]
    if \args[k]~isA(.Collection) then clean[k] = args[k]~string
  end
  r = .CmTeachMcp~new(st)~callAs(agent, tool, clean)
  if r["status"] == "ERROR" then do
    x = ctx~log(tool "refused" r["error"])
    return self~failed(self~codeFor(r["error"]), r["detail"])
  end
  /* the core's dispatcher hands out plain data only (String, Array, Directory) and at most 4096 values a
     result; numbers and booleans go out as their text. A lesson's bodyJson is the sealed version exactly as
     signed. A list too large for one answer goes out as summaries, each to be read with teach.lesson. */
  r~remove("status")
  if r~hasIndex("lessons") then if self~size(r["lessons"]) > 3000 then do
    short = .Array~new
    do l over r["lessons"]
      o = .Directory~new
      do k over .array~of("id", "state", "title", "whatThisDoes", "kind", "profile", "version", "sha256", "sealedAt", "asOf", "host")
        if l~hasIndex(k) then o[k] = l[k]
      end
      o["note"] = "Summary only: this answer was too large. Read the lesson with teach.lesson."
      short~append(o)
    end
    r["lessons"] = short
    r["truncated"] = "true"
  end
  out = self~plain(r)
  /* dev4 (MT02, MT03): one fact for each answered call. What a call weighs is the core's to say, never ours. */
  if \ctx~meter(self~meterFor(tool), 1) then x = ctx~log("not metered:" tool)
  x = ctx~log(tool "answered")
  return self~ok(out, "OK")

::method meterFor private
  use strict arg tool
  select
    when tool == "teach.report" then return "teach.reports"
    when tool == "teach.propose" then return "teach.proposals"
    otherwise return "teach.lookups"
  end

::method plain private
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.CmTeachNum) then return v~text~string
  if v~isA(.CmTeachBool) then return v~text~string
  if v~isA(.Directory) then do
    d = .Directory~new
    do k over v~allIndexes
      d[k] = self~plain(v[k])
    end
    return d
  end
  if v~isA(.Array) then do
    a = .Array~new
    do e over v
      a~append(self~plain(e))
    end
    return a
  end
  return v~string

::method size private
  /* the number of values in a tree, as the dispatcher counts them */
  use strict arg v
  if v == .nil then return 1
  n = 1
  if v~isA(.Directory) then do k over v~allIndexes
    n = n + self~size(v[k])
  end
  else if v~isA(.Array) then do e over v
    n = n + self~size(e)
  end
  return n

::method jsonField private
  /* the parsed JSON of a text argument, or .nil */
  use strict arg args, name
  if \args~hasIndex(name) then return .nil
  signal on syntax name bad
  return .CmTeachJson~parse(args[name]~string)
bad:
  return .nil

::method codeFor private
  /* Teach's own names onto the core's fixed list (design 6.3) */
  use strict arg teachCode
  select
    when teachCode == "BAD_ARGUMENTS" then return "INVALID_ARGUMENT"
    when teachCode == "NO_SUCH_TOOL" then return "INVALID_ARGUMENT"
    when teachCode == "OUT_OF_SCOPE" then return "REFUSED_SCOPE"
    when teachCode == "NOT_FOUND" then return "NOT_FOUND"
    otherwise return "INTERNAL"
  end
