/* RulesPaste.cls -- code for a customer to paste: it calls an endpoint, with the
 *  endpoint's own names in it. It never holds a rule or a secret. And: what a new
 *  release would break in code that was pasted before.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesReport.cls"
::requires "RulesSay.cls"
::requires "RulesBook.cls"
::requires "RulesDuty.cls"
::requires "RulesClients.cls"

::class RulesPaste public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-23"
::constant languages "html javascript python php curl oorexx ai"
::constant site "https://cornerman.rasenfalcon.com"

/* what callers of the old release would notice: an array of text */
::method breaks class
  use strict arg old, new
  a = .array~new; o = self~shape(old); n = self~shape(new)
  do p over o["takes"]~allIndexes~sort
    if \n["takes"]~hasIndex(p) then do; a~append("the parameter" p "is gone"); iterate; end
    a~appendAll(self~narrower(p, o["takes"][p], n["takes"][p], "the parameter"))
    if n["needs"]~hasItem(p) & \o["needs"]~hasItem(p) then a~append("the parameter" p "is now required")
  end
  do p over n["needs"]; if \o["takes"]~hasIndex(p) then a~append("the parameter" p "is new and required"); end
  do r over o["gives"]~allIndexes~sort
    if \n["gives"]~hasIndex(r) then do; a~append("the result" r "is gone"); iterate; end
    f = o["gives"][r]; g = n["gives"][r]; if f~type \== g~type then do; a~append("the result" r "was" f~type "and is" g~type); iterate; end
    if f~values \== .nil then do; if g~values == .nil then a~append("the result" r "can now be anything"); else do v over g~values; if \f~values~hasItem(v) then a~append("the result" r "can now be" .RulesField~pretty(f~type, v)); end; end
  end
  p = old["record"]["definition"]["public"]; q = new["record"]["definition"]["public"]
  if p \== .nil then do; if q == .nil then a~append("web pages can no longer ask"); else do k over .array~of("sites", "results"); have = .array~new; do x over q[k]; have~append(x~string); end; do x over p[k]; if \have~hasItem(x~string) then a~append("web pages lose" k~left(k~length - 1) x~string); end; end; end
  return a
::method narrower class private
  use strict arg p, f, g, what
  a = .array~new; if f~type \== g~type | f~list \= g~list then return .array~of(what p "was" f~type "and is" g~type)
  if f~type == "ROWS" then do
    do c over g~columns; h = g~cellOf(c)~default; if f~cellOf(c) == .nil then do; if h == .nil then a~append(what p "needs the column" c "in each row now"); iterate; end; was = f~cellOf(c)~default
      if was \== .nil then if h == .nil then a~append(what p "needs the column" c "in each row now"); else if h \== was then a~append(what p || ": a row without" c "counts as" .RulesField~pretty(g~cellOf(c)~type, h) "now, and not as" .RulesField~pretty(f~cellOf(c)~type, was))
      a~appendAll(self~narrower(p || "." || c, f~cellOf(c), g~cellOf(c), what))
    end
    return a
  end
  if g~values \== .nil then do; if f~values == .nil then a~append(what p "takes only some values now"); else do v over f~values; if \g~values~hasItem(v) then a~append(what p "no longer takes" .RulesField~pretty(f~type, v)); end; end
  if g~min \== "" then if f~min == "" then a~append(what p "has a lowest value now"); else if g~min > f~min then a~append(what p "has a higher lowest value")
  if g~max \== "" then if f~max == "" then a~append(what p "has a highest value now"); else if g~max < f~max then a~append(what p "has a lower highest value")
  if g~whole & \f~whole then a~append(what p "must be a whole number now")
  return a
::method shape class private
  use strict arg w
  d = .directory~new; d["takes"] = .directory~new; d["gives"] = .directory~new; d["needs"] = w["record"]["required"]; e = w["endpoint"]
  if w["record"]["definition"]["parameters"] \== .nil then do p over w["record"]["definition"]["parameters"]; d["takes"][p["name"]~string] = e~fields[p["name"]~string]; end
  do o over e~outputs; d["gives"][o] = e~output[o]; end
  return d

/* the snippet: an object with code, where it goes, and what to know */
::method snippet class
  use strict arg name, w, language, site, stage
  if wordpos(language, self~languages) = 0 then return .RulesBook~failed("INVALID_ARGUMENT", "a language is one of" self~languages~changeStr(" ", ", "))
  if site == "" then site = self~site; if site~left(8) \== "https://" | site~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789./:-") > 0 then return .RulesBook~failed("INVALID_ARGUMENT", "site is https:// and a host name")
  site = site~strip("T", "/"); nl = "0A"x; s = self~shape(w); take = .array~new; def = w["record"]["definition"]; if def["parameters"] \== .nil then do p over def["parameters"]; take~append(p["name"]~string); end
  out = w["endpoint"]~outputs[1]; pub = def["public"]; if language == "html" & pub \== .nil then out = pub["results"][1]~string; f = w["endpoint"]~output[out]; good = self~best(f); one = .RulesSay~json(good)
  r = .directory~new; r["endpoint"] = name; r["language"] = language; r["release"] = w["release"]; r["notes"] = .array~new; ex = .directory~new; do p over take; ex[p] = self~sample(s["takes"][p]); end
  r["files"] = .array~new
  /* an endpoint that asks an LLM takes as long as the LLM: the core waits up to 60 seconds for a question */
  slow = self~asksLlm(def, w["stage"]); most = 15; if slow then most = 90
  /* a number, a date or free text: there is no value to compare with that means anything, so the code keeps it */
  open_ = f~values == .nil & f~type \== "BOOLEAN"
  key = "The key is not in the code. Make one on the page /programs, and put it in the environment as CORNERMAN_KEY."
  select
    when language == "html" then do
      with = .array~new; inputs = ""
      do p over take; if s["takes"][p]~list then do; r["notes"]~append(p "is a list, and one input gives one value: a page cannot send it yet. Let your server ask."); iterate; end; with~append(p || ": #" || self~id(p)); inputs = inputs || self~input(p, s["takes"][p], nl); end
      v = good; if v~isA(.JSONBoolean) then v = one; v = v~string
      c = '<script src="/decide.js" data-url="' || site || '" data-key="YOUR-PUBLIC-KEY" defer></script>' || nl || nl
      if open_ then c = c || inputs || nl || "<p>" || self~esc(out) || ':' '<span data-decide="' || name || '" data-with="' || with~makeString("L", ", ") || '" data-text="' || out || '" hidden></span></p>' || nl
      else c = c || inputs || nl || '<div data-decide="' || name || '" data-with="' || with~makeString("L", ", ") || '" data-show="' || out "=" self~esc(v) || '" hidden>' || nl || "  This is shown when" out "is" self~esc(v) || "." || nl || "</div>" || nl
      r["files"]~append(.RulesClients~file("decide.js")); r["where"] = "in the page: the script line once, the rest where it is needed. Put decide.js on your own site. If your page has these inputs already, keep yours and use their selectors in data-with."
      r["notes"]~append("NOT YET: Cornerman has no address for web pages, so this shows nothing today. Until it has, let your own server ask, with the code for javascript, php or python.")
      r["notes"]~append("What is hidden is still in the page. The server must ask again before it does anything.")
      if pub == .nil then r["notes"]~append('This endpoint does not let web pages ask yet. Add to its definition: "public": {"sites": ["https://your.site"], "results": ["' || out || '"]}')
      if .RulesDuty~solely(def["data"]) then r["notes"]~append("This is a significant decision about a person. A page may show it, but take it on the server, where the receipt and the notice are kept and sent.")
    end
    when language == "python" then do
      plain = .true; do p over take; if \self~pyName(p) then plain = .false; end; a = .array~new
      do p over take; if plain then a~append(p || "=" || self~py(ex[p])); else a~append(self~py(p) || ":" self~py(ex[p])); end
      t = a~makeString("L", ", "); if \plain then t = "{" || t || "}"; if t \== "" then t = "," t
      c = "from cornerman_rules import decide" || nl || nl; ask = "decide(" || self~py(name) || t || ")[" || self~py(out) || "]"
      if open_ then c = c || "value =" ask || nl; else c = c || "if" ask "==" self~py(good) || ":" || nl || "    ..." || nl
      r["where"] = "in your program. Put cornerman_rules.py beside it: one file, no other packages."; r["files"]~append(.RulesClients~file("cornerman_rules.py"))
      r["notes"]~append("Without a decision it raises NoDecision: it never says yes by default."); r["notes"]~append(key)
    end
    when language == "javascript" then do
      c = "async function decide(name, parameters) {" || nl || '  const key = (process.env.CORNERMAN_KEY || "").trim();' || nl || '  if (!/^[!-~]*$/.test(key)) throw new Error("CORNERMAN_KEY holds a character that no key has");' || nl || '  const r = await fetch("' || site || '/api/decide/" + name, {' || nl || '    method: "POST", redirect: "error", signal: AbortSignal.timeout(' || most * 1000 || '),' || nl || '    headers: { "content-type": "application/json", authorization: "Bearer " + key },' || nl || '    body: JSON.stringify({ parameters, stage: "' || stage || '" })' || nl || "  });" || nl || "  const d = await r.json().catch(() => ({ code: 'HTTP ' + r.status }));" || nl || '  if (d.status !== "DECIDED") throw new Error(["no decision", d.status || d.error || d.code, d.why || d.detail, r.status === 401 && "put a key into CORNERMAN_KEY"].filter(Boolean).join(": "));' || nl || "  return d.result;" || nl || "}" || nl || nl
      ask = "(await decide(" || .RulesSay~json(name) || "," .RulesSay~json(ex) || "))[" || .RulesSay~json(out) || "]"
      if open_ then c = c || "const value =" ask || ";" || nl; else c = c || "if (" || ask "===" one || ") {" || nl || "  // ..." || nl || "}" || nl
      r["where"] = "on your server (Node 18 or later). Not in a web page: there it would show your key. For a page take html."; r["notes"]~append(key)
    end
    when language == "php" then do
      c = "<?php" || nl || "function decide($name, $parameters) {" || nl || "  $key = trim((string) getenv('CORNERMAN_KEY'));" || nl || "  if (!preg_match('/^[!-~]*$/D', $key)) throw new RuntimeException('CORNERMAN_KEY holds a character that no key has');" || nl || "  $c = curl_init('" || site || "/api/decide/' . rawurlencode($name));" || nl || "  curl_setopt_array($c, [CURLOPT_POST => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => " || most || "," || nl || "    CURLOPT_HTTPHEADER => ['content-type: application/json', 'authorization: Bearer ' . $key]," || nl || "    CURLOPT_POSTFIELDS => json_encode(['parameters' => (object) $parameters, 'stage' => '" || stage || "'])]);" || nl || "  $d = json_decode((string) curl_exec($c), true); $http = curl_getinfo($c, CURLINFO_RESPONSE_CODE);" || nl || "  if (($d['status'] ?? '') !== 'DECIDED') throw new RuntimeException('no decision: ' . ($d['status'] ?? $d['error'] ?? $d['code'] ?? ('HTTP ' . $http)) . ': ' . ($d['why'] ?? $d['detail'] ?? '') . ($http === 401 ? ' Put a key into CORNERMAN_KEY.' : ''));" || nl || "  return $d['result'];" || nl || "}" || nl || nl
      a = .array~new; do p over take; a~append(self~ph(p) "=>" self~ph(ex[p])); end
      ask = "decide(" || self~ph(name) || ", [" || a~makeString("L", ", ") || "])[" || self~ph(out) || "]"
      if open_ then c = c || "$value =" ask || ";" || nl; else c = c || "if (" || ask "===" self~ph(good) || ") {" || nl || "  // ..." || nl || "}" || nl
      r["where"] = "on your server (PHP 7 or later with curl)."; r["notes"]~append(key)
    end
    when language == "curl" then do
      b = .directory~new; b["parameters"] = ex; b["stage"] = stage
      c = "curl -sS --max-time" most site || "/api/decide/" || name "\" || nl || '  -H "content-type: application/json" -H "authorization: Bearer $CORNERMAN_KEY" \' || nl || "  -d '" || .RulesSay~json(b)~changeStr("'", "'\''") || "'" || nl
      r["where"] = "in a shell, to try it."; r["notes"]~append(key)
    end
    when language == "oorexx" then do
      a = .array~new; do p over take; a~append(self~rx(p) || "," self~rx(ex[p])); end
      c = "d = .Decide~ask(" || self~rx(name) || ", .Decide~with(" || a~makeString("L", ", ") || "))" || nl
      if open_ then c = c || "answer = d[" || self~rx(out) || "]"; else c = c || "if d[" || self~rx(out) || "] ==" self~rx(good) "then say" self~rx("...")
      c = c || nl || nl || '::requires "decide.cls"' || nl
      r["where"] = "in your program. Put decide.cls beside it; it needs json.cls, which comes with ooRexx, and curl."; r["files"]~append(.RulesClients~file("decide.cls")); r["notes"]~append("Without a decision it raises a syntax condition: it never says yes by default."); r["notes"]~append(key)
    end
    otherwise do
      d = .RulesReport~contract(name, stage, w)
      c = "The business rule" .RulesSay~quoted(name) "is decided by an API. Do not write its rules into the code, do not copy values or limits out of it, and do not guess them: they change, some of them on dates that are set already. Call the endpoint each time it matters." || nl || nl
      c = c || "POST" site || "/api/decide/" || name || nl || 'Headers: content-type: application/json; authorization: Bearer <the environment variable CORNERMAN_KEY>. Only on the server; never put this key in a page or in the code.' || nl || 'Body: {"parameters": {...}, "stage": "' || stage || '"}' || nl || nl || "Parameters:" || nl
      do p over d["parameters"]; q = "optional"; if p["required"]~value then q = "required"; t = p["type"]~lower; if p["type"] == "ROWS" then t = "a list of" p["allowed"]; else do; if p["list"] \== .nil then t = "a list, each item a" t; if p["allowed"] \== "" then t = t || "," p["allowed"]; end; if p["title"] \== "" then t = t || "." p["title"]; c = c || "-" p["name"] "(" || q || "):" t || nl; end
      c = c || nl || "Answer: JSON. When status is DECIDED, result has:" || nl; do p over d["returns"]; t = p["type"]~lower; if p["allowed"] \== "" then t = t || "," p["allowed"]; c = c || "-" p["name"] || ":" t || nl; end
      c = c || nl || "Rules for the code that you write:" || nl || "1. Any status other than DECIDED, any error and any timeout mean: no decision. Stop or ask for what is missing (missing, invalid, open). Never go on as if the answer were yes." || nl || "2. Do not keep an answer for longer than the request it is for. rulesChangeOn says when the rules in force change next; a new release can come before that." || nl
      if .RulesDuty~people(def["data"]) then c = c || "3. This decision is about a person. The answer has receipt and notice. Keep the receipt, give the person the notice, and offer the way to a review that the notice names. Do not log the parameters." || nl; else c = c || "3. Do not log parameters that are about people." || nl
      if pub \== .nil then c = c || "4. A web page may show the answer with decide.js. The server must still ask before it does anything." || nl
      r["where"] = "in the instructions of an AI that writes code: CLAUDE.md, AGENTS.md, or the prompt."
    end
  end
  if slow & language \== "html" then r["notes"]~append("This endpoint can ask an LLM. An answer can take a minute, so the code waits up to 90 seconds.")
  r["code"] = c; ch = w["changes"]; if ch \== .nil then if ch \== "" then r["notes"]~append("The rules in force change on" ch || ". Code that calls needs no change for that.")
  return r
::method asksLlm class private
  use strict arg def, stage
  if def["questions"] == .nil then return .false
  do q over def["questions"]
    s = q["from"]; if s == .nil then iterate; if s["kind"] == .nil then s = s[stage]
    if s \== .nil then if s["kind"] \== .nil then if s["kind"]~string == "LLM" then return .true
  end
  return .false
/* the most permissive value is the last of an ordered list; else the word yes, true, or the first */
::method best class private
  use strict arg f
  if f~type == "BOOLEAN" then return .RulesSay~bool(.true)
  if f~values \== .nil then do; do v over f~values; if v~string == "yes" then return "yes"; end; return .RulesSay~value(f, f~values[1]); end
  return self~sample(f)
::method sample class private
  use strict arg f
  if f~type == "ROWS" then do; x = .directory~new; do c over f~columns; x[c] = self~sample(f~cellOf(c)); end; return .array~of(x); end
  v = ""; if f~values \== .nil then v = f~values[1]
  select
    when f~type == "BOOLEAN" then x = .RulesSay~bool(.true)
    when f~type == "NUMBER" then do; if v == "" then do; v = 1; if f~min \== "" then v = f~min; if f~max \== "" then if v > f~max then v = f~max; end; x = .RulesSay~num(v); end
    when f~type == "DATE" then do; if v == "" then v = "20261223"; if f~min \== "" & v < f~min then v = f~min; if f~max \== "" then if v > f~max then v = f~max; x = .RulesField~pretty("DATE", v); end
    otherwise do; x = v~string; if v == "" then x = "text"; end
  end
  if f~list then return .array~of(x)
  return x
::method id class private
  use strict arg p
  return p~translate("--", "._")
::method esc class private
  use strict arg s
  return s~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(">", "&gt;")~changeStr('"', "&quot;")
::method input class private
  use strict arg p, f, nl
  i = 'id="' || self~id(p) || '"'
  select
    when f~values \== .nil & f~type \== "BOOLEAN" then do; num = ""; if f~type == "NUMBER" then num = ' data-type="number"'; o = '<option value=""></option>'; do v over f~values; x = self~esc(.RulesSay~value(f, v)~string); o = o || '<option>' || x || '</option>'; end; e = '<select' i || num || '>' || o || '</select>'; end
    when f~type == "NUMBER" then do; e = '<input' i 'type="number"'; if f~min \== "" then e = e 'min="' || f~min / 1 || '"'; if f~max \== "" then e = e 'max="' || f~max / 1 || '"'; if \f~whole then e = e 'step="any"'; e = e || '>'; end
    when f~type == "BOOLEAN" then e = '<input' i 'type="checkbox">'
    when f~type == "DATE" then e = '<input' i 'type="date">'
    otherwise e = '<input' i 'type="text">'
  end
  return '<label>' || p e || '</label>' || nl
::method pyName class private
  use strict arg p
  if p~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") > 0 | p~left(1)~datatype("W") then return .false
  return wordpos(p, "endpoint parameters answers False None True and as assert async await break class continue def del elif else except finally for from global if import in is lambda nonlocal not or pass raise return try while with yield") = 0
/* JSON text is a Python literal but for true, false and null */
::method py class private
  use strict arg v
  if v~isA(.JSONBoolean) then do; if v~value then return "True"; return "False"; end
  if v~isA(.Array) then do; a = .array~new; do x over v; a~append(self~py(x)); end; return "[" || a~makeString("L", ", ") || "]"; end
  return .RulesSay~json(v)
::method ph class private
  use strict arg v
  if v~isA(.JSONBoolean) | v~isA(.RulesNumber) then return .RulesSay~json(v)
  if v~isA(.Array) then do; a = .array~new; do x over v; a~append(self~ph(x)); end; return "[" || a~makeString("L", ", ") || "]"; end
  return "'" || v~string~changeStr("\", "\\")~changeStr("'", "\'") || "'"
::method rx class private
  use strict arg v
  if v~isA(.JSONBoolean) then do; if v~value then return ".JSONBoolean~true"; return ".JSONBoolean~false"; end
  if v~isA(.RulesNumber) then return v~string
  if v~isA(.Array) then do; a = .array~new; do x over v; a~append(self~rx(x)); end; return ".array~of(" || a~makeString("L", ", ") || ")"; end
  return '"' || v~string~changeStr('"', '""') || '"'
