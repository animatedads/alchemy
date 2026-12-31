/* RulesReport.cls -- the coverage report of an endpoint, as data and as one
 *  HTML page, and the description of its call (OpenAPI).
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesCheck.cls"

::class RulesReport public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-23"
/* w: what the desk opened; c: its check; u: counts of calls or .nil */
::method run class
  use strict arg name, what, w, c, u, day, now
  e = w["endpoint"]; rec = w["record"]; d = .directory~new; d["endpoint"] = name; d["title"] = e~title; d["of"] = what; d["release"] = w["release"]; d["digest"] = rec["digest"]; d["asOf"] = .RulesField~pretty("DATE", day); d["made"] = now
  d["status"] = c["status"]; d["gaps"] = c["gaps"]; d["proof"] = c["proof"]; d["findings"] = c["findings"]
  /* the days on which something begins or ends */
  days = .array~of(day)
  do r over e~rules
    if r~from \== "" then if r~from > day & \days~hasItem(r~from) then days~append(r~from)
    if r~until \== "" then do; n = date("S", date("B", r~until, "S") + 1, "B"); if n > day & \days~hasItem(n) then days~append(n); end
  end
  days = days~sort; place = ""; def = rec["definition"]; if def["regions"] \== .nil then place = def["regions"]["parameter"]~string
  where_ = .array~new; if place \== "" & rec["leaves"]~items > 0 then do x over rec["leaves"]; where_~append(x~string); end; else where_~append("")
  /* what is known not to hold everywhere */
  open = .false; proved = .true
  do f over c["findings"]; if f["code"] == "MORE" | f["severity"] == "ERROR" & \f~hasIndex("region") then open = .true; end
  do o over c["proof"]~allIndexes; if c["proof"][o]["proof"] \== "PROVED" | c["proof"][o]["conflicts"] \== "PROVED" then proved = .false; end
  when_ = .RulesField~new(self~map("name", "as-of date", "type", "DATE"))
  marks = .array~new
  do g over c["gaps"]; if \g~hasIndex("otherwise") then marks~append(.array~of("GAP", g["output"], g["where"])); end
  do f over c["findings"]; if f~hasIndex("region") then marks~append(.array~of("CONFLICT", f["output"], f["region"]["where"])); end
  tests = .array~new
  do m over marks
    t = .array~new; do k over .array~of(place, "as-of date")
      s = ""; if k \== "" then if m[3]~hasIndex(k) then s = m[3][k]
      if s == "" | s == "-" | s~left(6) == "tried:" then do; t~append(.nil); iterate; end
      if k == place then f = e~fields[place]; else f = when_
      t~append(.RulesTests~new(s, f, e~words))
    end
    tests~append(t)
  end
  d["periods"] = .array~new
  do i = 1 to days~items
    p = .directory~new; p["from"] = .RulesField~pretty("DATE", days[i]); p["until"] = ""; if i < days~items then p["until"] = .RulesField~pretty("DATE", date("S", date("B", days[i + 1], "S") - 1, "B"))
    p["places"] = .array~new
    do x over where_
      y = .directory~new; y["place"] = x; y["gaps"] = 0; y["conflicts"] = 0
      do n = 1 to marks~items
        if x \== "" & tests[n][1] \== .nil then if tests[n][1]~matches(x, .directory~new) \== 1 then iterate
        if tests[n][2] \== .nil then if tests[n][2]~matches(days[i], .directory~new) \== 1 then iterate
        if marks[n][1] == "GAP" then y["gaps"] = y["gaps"] + 1; else y["conflicts"] = y["conflicts"] + 1
      end
      y["state"] = "COVERED"; if \proved | open then y["state"] = "NOT_PROVED"
      if y["gaps"] > 0 then y["state"] = "GAPS"
      if y["conflicts"] > 0 then y["state"] = "CONFLICT"
      y["gaps"] = .RulesSay~num(y["gaps"]); y["conflicts"] = .RulesSay~num(y["conflicts"]); p["places"]~append(y)
    end
    d["periods"]~append(p)
  end
  /* the rules, their dates, what is wrong with them, what they did */
  d["rules"] = .array~new; helpers = .set~new; do n over e~derived~allIndexes; helpers~put(e~derived[n][1]); end
  do r over e~rules
    m = rec["meta"][r~id]; x = .directory~new; if m \== .nil then do k over m~allIndexes; x[k] = m[k]; end
    x["state"] = "IN_FORCE"; if r~from \== "" then if r~from > day then x["state"] = "COMING"; if r~until \== "" then if r~until < day then x["state"] = "ENDED"
    x["helper"] = .RulesSay~bool(helpers~hasIndex(r~id)); x["mandatory"] = .RulesSay~bool(r~mandatory); x["warnings"] = .array~new
    do f over c["findings"]; if f["rule"] == r~id then x["warnings"]~append(f["message"]); end
    x["decided"] = .RulesSay~num(0); if u \== .nil then if u["rules"]~hasIndex(r~id) then x["decided"] = u["rules"][r~id]
    x["noSource"] = .RulesSay~bool(\x~hasIndex("source")); d["rules"]~append(x)
  end
  if u == .nil then d["calls"] = .nil; else d["calls"] = u
  return d

/* ---- the page ---- */
::method esc class
  use strict arg s
  return s~string~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(">", "&gt;")~changeStr('"', "&quot;")~changeStr("'", "&#39;")
::method page class
  use strict arg d
  h = .MutableBuffer~new; nl = "0A"x; e = self; st = d["status"]~changeStr("_", " ")~lower
  title = d["endpoint"]; if d["title"] \== "" then title = d["title"]
  h~append('<!DOCTYPE html>', nl, '<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Coverage of ', e~esc(d["endpoint"]), '</title>', nl)
  h~append('<style>body{font:15px/1.5 system-ui,sans-serif;margin:0;color:#1d2733;background:#f6f7f9}main{max-width:1080px;margin:0 auto;padding:28px 20px 60px}h1{font-size:26px;margin:0}h2{font-size:18px;margin:34px 0 10px}p{margin:6px 0}.q{color:#5a6675}table{border-collapse:collapse;width:100%;background:#fff}th,td{border:1px solid #dde2e8;padding:7px 9px;text-align:left;vertical-align:top}th{background:#eef1f5;font-weight:600}.w{overflow-x:auto}.s{display:inline-block;padding:1px 8px;border-radius:9px;font-size:13px;white-space:nowrap}.COVERED,.IN_FORCE{background:#dcf1e3;color:#11532b}.GAPS{background:#ffe9c7;color:#6b4100}.CONFLICT{background:#fbd9d6;color:#7c1710}.NOT_PROVED,.COMING{background:#dfe8f7;color:#1f3f75}.ENDED{background:#e6e8eb;color:#4a5461}code{font-size:13px}</style></head><body><main>', nl)
  h~append('<h1>', e~esc(title), '</h1><p class="q">Coverage of <b>', e~esc(d["endpoint"]), '</b>, ', e~esc(d["of"]), ', release ', e~esc(d["release"]), ', from ', e~esc(d["asOf"]), '. Made ', e~esc(d["made"]), '.</p>')
  h~append('<p>The rules are <b>', e~esc(st), '</b>.</p>', nl, '<h2>Is every allowed call covered?</h2><div class="w"><table><tr><th>In force</th>')
  do y over d["periods"][1]["places"]; n = y["place"]; if n == "" then n = "Everywhere"; h~append('<th>', e~esc(n), '</th>'); end; h~append('</tr>', nl)
  do p over d["periods"]
    t = "from" p["from"]; if p["until"] \== "" then t = p["from"] "to" p["until"]
    h~append('<tr><td>', t, '</td>')
    do y over p["places"]; w = y["state"]~changeStr("_", " ")~lower; if y["state"] == "GAPS" then w = y["gaps"]~string "gap" || copies("s", y["gaps"]~string \= 1); if y["state"] == "CONFLICT" then w = y["conflicts"]~string "conflict" || copies("s", y["conflicts"]~string \= 1); h~append('<td><span class="s ', y["state"], '">', w, '</span></td>'); end
    h~append('</tr>', nl)
  end
  h~append('</table></div><p class="q">Covered: some rule speaks and the rules agree, for every allowed call. Not proved: nothing wrong was found, and not every case was looked at.</p>', nl)
  if d["gaps"]~items > 0 then do
    h~append('<h2>Where no rule speaks</h2><div class="w"><table><tr><th>Answer</th><th>When</th><th>A call that shows it</th><th>Then</th></tr>', nl)
    do g over d["gaps"]; then_ = "no answer"; if g~hasIndex("otherwise") then then_ = "otherwise:" .RulesSay~json(g["otherwise"]); h~append('<tr><td>', e~esc(g["output"]), '</td><td>', e~esc(g["when"]), '</td><td><code>', e~esc(.RulesSay~json(g["example"])), '</code>', self~when(g~hasIndex("answers"), ' with the answers <code>' || e~esc(.RulesSay~json(g["answers"])) || '</code>'), ' on ', e~esc(g["asOf"]), '</td><td>', e~esc(then_), '</td></tr>', nl); end
    h~append('</table></div>', nl)
  end
  bad = .array~new; do f over d["findings"]; if f["severity"] == "ERROR" then bad~append(f); end
  if bad~items > 0 then do; h~append('<h2>Conflicts and failures</h2><ul>'); do f over bad; h~append('<li>', e~esc(f["message"]), '</li>'); end; h~append('</ul>', nl); end
  u = d["calls"]
  h~append('<h2>Rules</h2><div class="w"><table><tr><th>Rule</th><th>Where</th><th>In force</th><th>State</th>', self~when(u \== .nil, '<th>Decided</th>'), '<th>Notes</th></tr>', nl)
  do r over d["rules"]
    n = r["rule"]; if n == .nil then iterate
    t = '<b>' || e~esc(n) || '</b> revision' r["revision"]~string; if r~hasIndex("title") then t = t || '<br>' || e~esc(r["title"]); if r~hasIndex("source") then t = t || '<br><span class="q">' || e~esc(r["source"]) || '</span>'
    p = "everywhere"; if r~hasIndex("regions") then p = r["regions"]~makeString("L", ", "); if r~hasIndex("exceptRegions") then p = p "except" r["exceptRegions"]~makeString("L", ", ")
    i = "always"; if r["from"] \== "" then i = "from" r["from"]; if r["until"] \== "" then if r["from"] == "" then i = "until" r["until"]; else i = r["from"] "to" r["until"]
    a = .array~new; do x over r["warnings"]; a~append(e~esc(x)); end; if r["mandatory"]~value then a~append("mandatory"); if r["helper"]~value then a~append("read by other rules"); if r["noSource"]~value then a~append("no source given")
    if u \== .nil then if r["state"] == "IN_FORCE" & r["decided"]~string = 0 & \r["helper"]~value then a~append("has not decided a call yet")
    h~append('<tr><td>', t, '</td><td>', e~esc(p), '</td><td>', i, '</td><td><span class="s ', r["state"], '">', r["state"]~changeStr("_", " ")~lower, '</span></td>', self~when(u \== .nil, '<td>' || r["decided"]~string || '</td>'), '<td>', a~makeString("L", "<br>"), '</td></tr>', nl)
  end
  h~append('</table></div>', nl, '<h2>Calls</h2>')
  if u == .nil then h~append('<p>No calls counted.</p>')
  else do
    h~append('<p>', u["calls"]~string, ' calls from ', e~esc(u["first"]), ' to ', e~esc(u["last"]), '. Only counts are kept: no parameters and no answers.</p><ul>', nl)
    do k over .array~of(.array~of("status", "calls that were"), .array~of("results", "results"), .array~of("asked", "question used"), .array~of("assumed", "of these, assumed because nobody answered"), .array~of("unanswered", "question left open"), .array~of("otherwise", "answered by otherwise"), .array~of("gateway", "gateway"))
      if u[k[1]] \== .nil then do x over u[k[1]]~allIndexes~sort; h~append('<li>', k[2], ' <b>', e~esc(x~changeStr("_", " ")), '</b>: ', u[k[1]][x]~string, '</li>', nl); end
    end
    h~append('</ul>')
  end
  h~append('<p class="q">Release digest <code>', e~esc(d["digest"]), '</code></p></main></body></html>', nl)
  return h~string
::method when class private
  use strict arg yes, text
  if yes then return text
  return ""

/* ---- how to call it ---- */
::method contract class
  use strict arg name, what, w
  e = w["endpoint"]; rec = w["record"]; d = .directory~new; d["endpoint"] = name; d["title"] = e~title; d["of"] = what; d["release"] = w["release"]; d["digest"] = rec["digest"]
  d["parameters"] = .array~new; props = .directory~new; need = .array~new
  if rec["definition"]["parameters"] \== .nil then do p over rec["definition"]["parameters"]
    f = e~fields[p["name"]~string]; x = .directory~new; x["name"] = f~name; x["type"] = f~type; x["allowed"] = f~choices; if f~list then x["list"] = .RulesSay~bool(.true); if f~type == "ROWS" then do; x["columns"] = .array~new; do c over f~columns; y = .directory~new; y["name"] = c; y["type"] = f~cellOf(c)~type; y["allowed"] = f~cellOf(c)~choices; x["columns"]~append(y); end; end; x["title"] = ""; if p["title"] \== .nil then x["title"] = p["title"]
    req = rec["required"]~hasItem(f~name); x["required"] = .RulesSay~bool(req); if req then need~append(f~name); d["parameters"]~append(x); props[f~name] = self~schema(f); if x["title"] \== "" then props[f~name]["description"] = x["title"]
  end
  d["returns"] = .array~new; back = .directory~new
  do o over e~outputs; f = e~output[o]; x = .directory~new; x["name"] = o; x["type"] = f~type; x["allowed"] = f~choices; d["returns"]~append(x); back[o] = self~schema(f); end
  d["questions"] = .array~new; do q over w["questions"]~allIndexes~sort; y = w["questions"][q]; x = .directory~new; x["name"] = q; x["ask"] = y~ask; x["allowed"] = y~allowed; x["callerMayAnswer"] = .RulesSay~bool(y~callerMayAnswer); x["sends"] = y~sends; d["questions"]~append(x); end
  /* OpenAPI 3.1 */
  body = self~object(self~map("parameters", self~object(props, need), "stage", .RulesSay~read('{"type":"string","enum":["dev","live","prod"],"default":"prod"}'), "asOf", .RulesSay~read('{"type":"string","format":"date","description":"The day the rules must be in force; today when absent"}'), "answers", .RulesSay~read('{"type":"object","description":"Answers to questions that the caller may answer"}')), .array~of("parameters"))
  answer = self~object(self~map("status", .RulesSay~read('{"type":"string","enum":["DECIDED","QUESTIONS","CLARIFY","GAP","CONFLICT","INVALID","RULE_ERROR"]}'), "result", self~object(back, .array~new), "release", .RulesSay~read('{"type":"string"}'), "digest", .RulesSay~read('{"type":"string"}'), "mark", .RulesSay~read('{"type":"string","description":"A short name for this answer, for a case or a file. The same call gives the same"}'), "because", .RulesSay~read('{"type":"array","items":{"type":"object"}}'), "restsOnAnswers", .RulesSay~read('{"type":"boolean"}')), .array~of("status", "result"))
  answer~remove("additionalProperties")
  api = .RulesSay~read('{"openapi":"3.1.0","info":{},"paths":{}}'); api["info"]["title"] = name; if e~title \== "" then api["info"]["title"] = e~title; api["info"]["version"] = "release" w["release"]
  post = .RulesSay~read('{"responses":{"200":{"description":"The decision, or why there is none"},"422":{"description":"A parameter is missing or not allowed"},"404":{"description":"No such endpoint, or nothing in this stage"}}}'); post["operationId"] = name
  post["requestBody"] = .RulesSay~read('{"required":true,"content":{"application/json":{}}}'); post["requestBody"]["content"]["application/json"]["schema"] = body
  do c over .array~of("200", "422"); post["responses"][c]["content"] = .RulesSay~read('{"application/json":{}}'); post["responses"][c]["content"]["application/json"]["schema"] = answer; end
  api["paths"]["/api/decide/" || name] = self~map("post", post); d["openapi"] = api
  return d
/* names and values, two by two (setEntry would change the case of a name) */
::method map class private
  d = .directory~new; do i = 1 to arg() by 2; d[arg(i)] = arg(i + 1); end
  return d
::method object class private
  use strict arg props, need
  x = .directory~new; x["type"] = "object"; x["properties"] = props; x["additionalProperties"] = .RulesSay~bool(.false); if need~items > 0 then x["required"] = need
  return x
::method schema class
  use strict arg f
  s = .directory~new
  select
    when f~type == "NUMBER" then do; s["type"] = "number"; if f~whole then s["type"] = "integer"; if f~min \== "" then s["minimum"] = .RulesSay~num(f~min); if f~max \== "" then s["maximum"] = .RulesSay~num(f~max); end
    when f~type == "BOOLEAN" then s["type"] = "boolean"
    when f~type == "DATE" then do; s["type"] = "string"; s["format"] = "date"; end
    when f~type == "RELATION" then s["type"] = "array"
    when f~type == "ROWS" then do; props = .directory~new; do c over f~columns; props[c] = self~schema(f~cellOf(c)); end; s = self~object(props, f~needed); s["additionalProperties"] = .RulesSay~bool(.true); end
    otherwise s["type"] = "string"
  end
  if f~values \== .nil then do; a = .array~new; do v over f~values; a~append(.RulesSay~value(f, v)); end; s["enum"] = a; end
  if f~default \== .nil then s["default"] = .RulesSay~value(f, f~default)
  if f~list then do; l = .directory~new; l["type"] = "array"; l["items"] = s; if f~type == "ROWS" then l["maxItems"] = .RulesSay~num(f~most); return l; end
  return s
