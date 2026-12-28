/* AskerSurface.cls -- a test plugin for Cornerman v0.1-dev43 (tests only).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-27. */
::requires "CornermanPlugins.cls"

::class AskerSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-27"
::method GO protected
  v = arg(1, "A")
  a = self~toolArgs("asker.go", v)
  c = self~context(v)
  st = c~store("notes")
  if st~get("k") == .nil then x = st~put("k", "MINE")
  d = .directory~new
  d["before"] = c~meter("asker.work", 1)
  h = .directory~new
  h["text"] = a["text"]
  signal on syntax name broke
  r = c~call("house." || a["what"], h)
  d["code"] = r~code
  d["detail"] = ""
  if r~detail \== .nil then d["detail"] = r~detail~string
  if a["what"] == "note" then do k over r~value~allIndexes
    d["got_" || k] = r~value[k]~string
  end
  if a["what"] == "far" then d["value"] = r~value~string
  signal after
broke:
  d["code"] = "ERROR" condition("O")~code
after:
  d["mine"] = st~get("k")
  d["id"] = c~pluginId
  d["request"] = c~requestId
  d["reach"] = (c~store("house") == .nil & c~store("../house/notes") == .nil)
  d["after"] = c~meter("asker.work", 1)
  d["theirmeter"] = c~meter("house.work", 9)
  return self~ok(d, "DONE")
