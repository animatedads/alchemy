/* BothBench.cls -- the tools of both plugins at once, grounds and sheet, as their manifests describe them. The agent picks.
 *  Round 6 of the long trial. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
::requires "MattersBench.cls"
::requires "PluginSheetBench.cls"
::class BothBench public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::method init
  expose g s
  use strict arg dir, now
  g = .MattersBench~new(dir"/grounds", now); s = .PluginSheetBench~new(dir"/sheet", now)
::method tools
  expose g s
  a = g~tools~strip; b = s~tools~strip
  return a~left(a~length - 1) || "," || b~substr(2)
::method do
  expose g s
  use strict arg tool, a
  if tool~left(6) == "sheet_" then return s~do(tool, a)
  return g~do(tool, a)
