/* CageSurface.cls - Steel Cage as a Cornerman plugin: one method for each tool.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.  Lane steel-cage.
 * This is all the code of the plugin's own folder, and it runs under Cornerman's guard.  The builder is the estate package oorexx_cornerman_cage, taken by name.
 * No network runs in this MI: the keeper starts each one elsewhere, sealed. */
::requires "CornermanPlugins.cls"
::requires "CageHome.cls"
::class CageSurface public subclass CmPluginSurface
::method module_version class; return "0.1-dev14"
::method module_lastChanged class; return "2027-01-01"
::method tool_kinds protected; return self~carry("kinds", arg(1, "A"))
::method tool_designs protected; return self~carry("designs", arg(1, "A"))
::method tool_open protected; return self~carry("open", arg(1, "A"))
::method tool_read protected; return self~carry("read", arg(1, "A"))
::method tool_place protected; return self~carry("place", arg(1, "A"))
::method tool_wire protected; return self~carry("wire", arg(1, "A"))
::method tool_unwire protected; return self~carry("unwire", arg(1, "A"))
::method tool_vlan protected; return self~carry("vlan", arg(1, "A"))
::method tool_change protected; return self~carry("change", arg(1, "A"))
::method tool_pair protected; return self~carry("pair", arg(1, "A"))
::method tool_user protected; return self~carry("user", arg(1, "A"))
::method tool_remove protected; return self~carry("remove", arg(1, "A"))
::method tool_write protected; return self~carry("write", arg(1, "A"))
::method tool_undo protected; return self~carry("undo", arg(1, "A"))
::method tool_delete protected; return self~carry("delete", arg(1, "A"))
::method tool_start protected; return self~carry("start", arg(1, "A"))
::method tool_state protected; return self~carry("state", arg(1, "A"))
::method tool_type protected; return self~carry("type", arg(1, "A"))
::method tool_screen protected; return self~carry("screen", arg(1, "A"))
::method tool_key protected; return self~carry("key", arg(1, "A"))
::method tool_web protected; return self~carry("web", arg(1, "A"))
::method tool_break protected; return self~carry("break", arg(1, "A"))
::method tool_rewind protected; return self~carry("rewind", arg(1, "A"))
::method tool_check protected; return self~carry("check", arg(1, "A"))
::method tool_sheet protected; return self~carry("sheet", arg(1, "A"))
::method tool_test protected; return self~carry("test", arg(1, "A"))
::method tool_keep protected; return self~carry("keep", arg(1, "A"))
::method tool_play protected; return self~carry("play", arg(1, "A"))
::method tool_stop protected; return self~carry("stop", arg(1, "A"))
::method carry private
  use strict arg tool, values; c = self~context(values); signal on syntax name shut; s = .CageHome~service; signal off syntax
  q = .directory~new; q["tenant"] = c~tenant; q["requestId"] = c~requestId; q["tool"] = tool; q["limits"] = c~limits; a = .directory~new; given = self~toolArgs("cage."tool, values); do k over given~allIndexes; a[k] = given[k]~string; end; q["arguments"] = a
  s~store~bind(c~tenant, c~store("designs")); r = s~call(q); s~store~release(c~tenant); if \r["ok"] then return self~failed(r["error"]["code"], r["error"]["detail"])
  if tool == "start" then c~meter("cage.starts", 1); else if wordPos(tool, "type key web break rewind test play") > 0 then c~meter("cage.steps", 1)
  v = self~typed(r["result"]); size = .CmJson~canon(v)~length; if size > .CmPluginAnswer~LIMIT - 1000 then return self~failed("INVALID_ARGUMENT", "the answer would be" size "bytes; ask for less in one call"); return self~ok(v, "DONE")
shut: return self~failed("PLUGIN_UNAVAILABLE", "the cage is not set up on this node")
::method typed private                     /* texts, numbers and yes-or-no as the doors take them; a byte that is no UTF-8 is shown as \xNN */
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.array) then do; o = .array~new; do i = 1 to v~items; o[i] = self~typed(v[i]); end; return o; end
  if v~isA(.CageYes) then return .CmJsonBool~new(v~is = 1)
  if v~isA(.CageNumber) then return .CmJsonNum~new(v~string)
  if v~isA(.directory) then do; o = .directory~new; do k over v~allIndexes; o[k] = self~typed(v[k]); end; return o; end
  t = v~string; if .CmJson~utf8(t) then return .JsonString~new(t); return .JsonString~new(cagePrintable(t))
