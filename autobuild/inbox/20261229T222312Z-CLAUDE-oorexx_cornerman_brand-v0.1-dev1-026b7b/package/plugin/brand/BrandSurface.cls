/* BrandSurface.cls - Brand as a Cornerman plugin: one method for each tool, and two for the person's yes or no.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 29 December 2026.  Lane brand-book.
 * This is all the code of the plugin's own folder. The book and its rules are the estate package oorexx_cornerman_brand, taken by name. */
::requires "CornermanPlugins.cls"
::requires "BrandHome.cls"
::class BrandSurface public subclass CmPluginSurface
::method module_version class; return "0.1-dev1"
::method module_lastChanged class; return "2026-12-29"
::method tool_guide protected; return self~carry("guide", arg(1, "A"))
::method tool_list protected; return self~carry("list", arg(1, "A"))
::method tool_open protected; return self~carry("open", arg(1, "A"))
::method tool_read protected; return self~carry("read", arg(1, "A"))
::method tool_set protected; return self~carry("set", arg(1, "A"))
::method tool_word protected; return self~carry("word", arg(1, "A"))
::method tool_channel protected; return self~carry("channel", arg(1, "A"))
::method tool_claim protected; return self~carry("claim", arg(1, "A"))
::method tool_story protected; return self~carry("story", arg(1, "A"))
::method tool_brief protected; return self~carry("brief", arg(1, "A"))
::method tool_check protected; return self~carry("check", arg(1, "A"))
::method tool_told protected; return self~carry("told", arg(1, "A"))
::method tool_effect protected; return self~carry("effect", arg(1, "A"))
::method tool_delete protected; return self~carry("delete", arg(1, "A"))
::method carry private
  use strict arg tool, values; c = self~context(values); s = .BrandHome~service
  q = .directory~new; q["tenant"] = c~tenant; q["tool"] = tool; a = .directory~new; given = self~toolArgs("brand."tool, values); do k over given~allIndexes; a[k] = given[k]~string; end; q["arguments"] = a
  s~store~bind(c~tenant, c~store("brands")); r = s~call(q); s~store~release(c~tenant); if \r["ok"] then return self~failed(r["error"]["code"], r["error"]["detail"])
  if tool == "brief" then c~meter("brand.briefs", 1); if tool == "check" then c~meter("brand.checks", 1)
  v = self~typed(r["result"], ""); if .CmJson~canon(v)~length > .CmPluginAnswer~LIMIT - 1000 then return self~failed("INVALID_ARGUMENT", "the answer would be too long for one call"); return self~ok(v, "DONE")
/* ---- a person's yes or no, on Cornerman's own page /approvals. No tool has these two (B2). ---- */
::method listWaiting protected
  c = self~context(arg(1, "A")); s = .BrandHome~service; s~store~bind(c~tenant, c~store("brands")); signal on syntax name none; w = s~waiting(c~tenant); signal off syntax; s~store~release(c~tenant)
  until = .DateTime~new~addMinutes(50)~toTimeZone(0)~isoDate~left(19) || "Z"; l = .array~new
  do x over w
    d = .directory~new; d["id"] = .JsonString~new(x["id"]~changeStr(":", "-")); d["kind"] = .JsonString~new("DECIDE"); t = x["brand"]~left(60)~strip "may say:" x["text"]; if t~length > 196 then t = t~left(193)"..."; d["what"] = .JsonString~new(t); d["expires"] = .JsonString~new(until); f = .array~new
    do k over .array~of("text", "evidence", "until", "places"); if x[k] \== "" then do; e = .directory~new; e["name"] = .JsonString~new(word("Claim Evidence Good_until Only_for", wordPos(k, "text evidence until places"))~changeStr("_", " ")); e["value"] = .JsonString~new(x[k]); f~append(e); end; end
    d["fields"] = f; l~append(d); if l~items = 20 then leave
  end
  o = .directory~new; o["waiting"] = l; return self~ok(o, "OK")
none: s~store~release(c~tenant); o = .directory~new; o["waiting"] = .array~new; return self~ok(o, "OK")
::method takeAnswer protected
  values = arg(1, "A"); c = self~context(values); a = self~toolArgs("brand.approval_answer", values); s = .BrandHome~service; parse value a["id"]~string with b "-" claim
  s~store~bind(c~tenant, c~store("brands")); r = s~answer(c~tenant, b":"claim, a["answer"]~string == "yes"); s~store~release(c~tenant); o = .directory~new
  if r["ok"] then do; o["state"] = .JsonString~new(word("DECLINED DONE", 1 + (r["result"]["state"] == "APPROVED"))); o["detail"] = .JsonString~new("The claim is" r["result"]["state"]~lower"."); end
  else do; o["state"] = .JsonString~new(word("FAILED GONE", 1 + (wordPos(r["error"]["code"], "NOT_FOUND CONFLICT") > 0))); o["detail"] = .JsonString~new(r["error"]["detail"]); end
  return self~ok(o, "OK")
::method typed private                     /* texts, numbers and yes-or-no as the doors take them */
  use strict arg v, key
  if v == .nil then return .nil
  if v~isA(.array) then do; o = .array~new; do i = 1 to v~items; o[i] = self~typed(v[i], key); end; return o; end
  if v~isA(.directory) then do; o = .directory~new; do k over v~allIndexes; o[k] = self~typed(v[k], k); end; return o; end
  t = v~string; if wordPos(key, .BrandJson~NUMBERS) > 0, t~datatype("N") then return .CmJsonNum~new(t + 0); if wordPos(key, .BrandJson~YESNO) > 0 then return .CmJsonBool~new(t == 1)
  if .CmJson~utf8(t) then return .JsonString~new(t); return .JsonString~new(t~translate(, xrange("80"x, "FF"x), "?"))
