/* CallerSurface.cls -- a test plugin that uses the two exports of branches, as the task plugin may (tests only, BE01-BE09).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 Dec 2026. */
::requires "CornermanPlugins.cls"
::class CallerSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-27"
::method toolGo protected
  v = arg(1, "A"); a = self~toolArgs("caller.go", v); c = self~context(v)
  h = .directory~new; do k over a~allIndexes; if k \== "what" then h[k] = a[k]; end
  d = .directory~new; d["value"] = "nothing"
  r = c~call("branches." || a["what"]~makeArray("@")[1], h); d["code"] = r~code; d["detail"] = ""; if r~detail \== .nil then d["detail"] = r~detail~string
  if r~value~isA(.directory) then do
    x = r~value; d["value"] = "a directory"
    if a["what"] == "book@1" then do
      d["idea"] = x["IDEA"]; d["lines"] = x["LINES"]; d["stale"] = x["STALE"]; d["chosen"] = ""
      if x["CHOSEN"] \== .nil then d["chosen"] = x["CHOSEN"]["PLAN"] x["CHOSEN"]["STEPS"][1]["ID"] x["CHOSEN"]["STEPS"][1]["TEXT"]
    end
    else do; d["done"] = x["CODE"]; d["id"] = x["ID"]; d["says"] = x["SAYS"]; end
    d["state"] = x["STATE"]
  end
  d["reach"] = "no"; if c~store("books") \== .nil then d["reach"] = "yes"
  return self~ok(d)
