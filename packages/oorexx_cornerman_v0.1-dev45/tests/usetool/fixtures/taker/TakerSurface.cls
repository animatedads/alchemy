/* TakerSurface.cls -- a test plugin for Cornerman v0.1-dev42 (tests only): it uses tools of remo, seals text and has things
 * to decide.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-26. */
::requires "CornermanPlugins.cls"

::class TakerSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-26"
::method GO protected
  v = arg(1, "A")
  a = self~toolArgs("taker.go", v)
  c = self~context(v)
  s = c~store("notes")
  out = .array~new
  n = s~get("passes")
  if n == .nil then n = ""
  x = s~put("before", "written before the first use")      /* before anything waits, a store writes: the plugin's own affair */
  x = c~meter("taker.work", 1)
  x = c~record("taker.went", "x")
  do q over .CmPluginAnswer~decode(a["calls"])
    g = q["args"]
    if a["how"] == "plain" then do k over g~allIndexes      /* as a plugin has its own texts: plain strings */
      g[k] = g[k]~string
    end
    if a["how"] == "has" then do      /* dev45 (PT14): only the question whether it is there */
      d = .directory~new
      d["tool"] = q["tool"]
      d["there"] = .CmJsonBool~new(c~hasTool(q["tool"]))
      out~append(d)
      iterate
    end
    r = c~tool(q["tool"], g, q["key"])
    if a["how"] == "chain" & r["state"] == "WAIT" then leave      /* the next use depends on this answer */
    d = .directory~new
    do k over .array~of("state", "why", "code", "detail")
      d[k] = r[k]
    end
    d["value"] = r["value"]
    d["ok"] = .CmJsonBool~new(r["ok"])
    out~append(d)
  end
  x = s~put("passes", n || "x")
  if a["how"] == "fail" then return self~failed("CONFLICT", "told to fail")
  return self~ok(out, "DONE")
::method SEALIT protected
  v = arg(1, "A")
  return self~ok(self~context(v)~seal(self~toolArgs("taker.sealit", v)["text"]), "DONE")
::method HOLDS protected
  v = arg(1, "A")
  a = self~toolArgs("taker.holds", v)
  return self~ok(.CmJsonBool~new(self~context(v)~sealHolds(a["text"], a["mark"])), "DONE")
::method PUTIT protected
  v = arg(1, "A")
  a = self~toolArgs("taker.putit", v)
  return self~ok(.CmJsonBool~new(self~context(v)~store("notes")~put(a["name"], a["text"])), "DONE")
::method GETIT protected
  v = arg(1, "A")
  t = self~context(v)~store("notes")~get(self~toolArgs("taker.getit", v)["name"])
  if t == .nil then t = "nothing"
  return self~ok(t, "DONE")
::method LISTWAITING protected
  t = self~context(arg(1, "A"))~store("notes")~get("waiting")
  if t == .nil then t = '{"waiting":[]}'
  return self~ok(.CmPluginAnswer~decode(t), "DONE")
::method TAKEANSWER protected
  v = arg(1, "A")
  a = self~toolArgs("taker.approval_answer", v)
  s = self~context(v)~store("notes")
  d = .directory~new
  d["state"] = s~get("how")
  if d["state"] == .nil then d["state"] = "DONE"
  if a["answer"] == "no" then d["state"] = "DECLINED"
  runs = s~get("runs")
  if runs == .nil then runs = ""
  x = s~put("runs", runs || a["id"] a["answer"] || ";")
  return self~ok(d, "DONE")
