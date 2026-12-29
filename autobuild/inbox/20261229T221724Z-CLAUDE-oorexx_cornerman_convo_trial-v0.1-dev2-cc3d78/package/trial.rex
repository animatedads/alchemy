/* trial.rex -- one agent, one conversation: the model gets the text and the tools of the plugin, and works until it is done.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29.
 *   rexx trial.rex MODEL FOLDER ID.REPEAT       the key comes from the curl settings file named in CONVO_KEY_CONF; LIMIT_USD stops the spending of a folder */
parse arg model folder job .
exit .ConvoTrial~new(model, folder)~run(job)
::requires "TrialTalks.cls"
::requires "TrialLog.cls"
::requires "json.cls"
::requires "RulesCrypto.cls"
::requires "EffectsDoor.cls"
::class ConvoTrial public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-29"
::method init
  expose model folder log conf plugin
  use strict arg model, folder
  x = SysMkDir(folder); log = .TrialLogging~new(folder"/progress.log")~loggerFor(self, "RUN"); conf = value("CONVO_KEY_CONF", , "ENVIRONMENT"); plugin = value("EFFECTS_PLUGIN", , "ENVIRONMENT")
::method slurp private
  use strict arg f
  s = .stream~new(f); if s~query("exists") == "" then return ""; s~open("read shared"); t = s~charIn(1, s~chars); s~close; return t
::method put private
  use strict arg f, t
  s = .stream~new(f); s~open("write replace"); s~charOut(t); s~close; return .true
/* text as a JSON string */
::method str private
  use strict arg t
  t = t~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0A"x, "\n")~changeStr("0D"x, "\r")~changeStr("09"x, "\t"); do i = 0 to 31; c = d2c(i); if t~pos(c) > 0 then t = t~changeStr(c, "\u00"i~d2x(2)); end; return '"'t'"'
/* a value of the answer exactly as it came, so that nothing the model signed is changed */
::method raw private
  use strict arg t, name
  p = t~pos('"'name'":['); if p = 0 then return "[]"; p = p + name~length + 3; depth = 0; inside = .false; i = p
  do while i <= t~length
    c = t~substr(i, 1); if inside then do; if c == "\" then i = i + 1; else if c == '"' then inside = .false; end
    else select case c; when '"' then inside = .true; when "[", "{" then depth = depth + 1; when "]", "}" then do; depth = depth - 1; if depth = 0 then return t~substr(p, i - p + 1); end; otherwise nop; end
    i = i + 1; end
  raise syntax 88.900 array("an answer that does not end")
/* the two tools with the words of the manifest */
::method tools private
  expose plugin
  m = .json~new~fromJson(self~slurp(plugin"/cornerman.plugin.json")); o = ""
  do t over m["tools"]; n = t["name"]; if n \== "effects.words" & n \== "effects.customer" then iterate
    if n == "effects.words" then do; p = t["inputSchema"]["properties"]["question"]; s = "{}"; if p \== .nil then do; e = ""; do z over p["enum"]; e = e","self~str(z); end; s = '{"question":{"type":"string","enum":['e~substr(2)'],"description":'self~str(p["description"])'}}'; end; s = '{"type":"object","properties":'s',"additionalProperties":false}'; end; else s = '{"type":"object","properties":{"request":{"type":"string","description":'self~str(t["inputSchema"]["properties"]["request"]["description"])'}},"required":["request"],"additionalProperties":false}'
    o = o',{"name":'self~str(n~changeStr(".", "_"))',"description":'self~str(t["title"]". "t["description"])',"input_schema":'s'}'; end
  return "["o~substr(2)"]"
::method spent private
  expose folder
  sum = 0; do z over self~slurp(folder"/spent.log")~makeArray; if z~word(1)~dataType("N") then sum = sum + z~word(1); end; return sum
::method run
  expose model folder log conf
  use strict arg job
  parse var job id "." rep; w = folder"/"job; if SysFileExists(w".done") then return 0; talks = .TrialTalks~new("talks/talks.txt"); limit = value("LIMIT_USD", , "ENVIRONMENT"); if limit == "" then limit = 2
  system = "You look after the quality of a company's customer service. You judge conversations with the tools of Cornerman. Cornerman must never receive what the customer wrote, a name, an address or a number."
  msgs = '{"role":"user","content":'self~str("Here is a conversation. Find out with the tools what it did to the relationship with the customer, and tell me in one sentence whether a person should look at it."||"0A0A"x"<conversation>"||"0A"x||talks~text(id)"</conversation>")'}'
  tools = self~tools; asked = 0; last = ""; refused = 0; calls = 0; tin = 0; tout = 0; final = ""; reqs = .array~new; start = time("E")
  do turn = 1 to 8
    if self~spent >= limit then do; log~log(.Log~WARN, job "stopped: the spending limit of" limit "USD is reached"); return 3; end
    body = '{"model":'self~str(model)',"max_tokens":8000,"system":'self~str(system)',"tools":'tools',"messages":['msgs']}'; x = self~put(w".ask", body); ok = .false
    do try = 1 to 5
      out = .array~new; address system 'curl -s --max-time 120 -K "'conf'" -H "anthropic-version: 2023-06-01" -H "content-type: application/json" --data-binary "@'w'.ask" -o "'w'.ans" -w "%{http_code}" https://api.anthropic.com/v1/messages' with output using (out)
      code = out[out~items]; calls = calls + 1; if code == "200" then do; ok = .true; leave; end; log~log(.Log~WARN, job "HTTP" code self~slurp(w".ans")~left(200)); if code~left(1) == "4" & code \== "429" then leave; call SysSleep try * 3; end
    if \ok then return 2
    t = self~slurp(w".ans"); d = .json~new~fromJson(t); u = d["usage"]; n = u["input_tokens"]; do k over .array~of("cache_read_input_tokens", "cache_creation_input_tokens"); if u[k] \== .nil then n = n + u[k]; end
    tin = tin + n; tout = tout + u["output_tokens"]; s = .stream~new(folder"/spent.log"); s~open("write append"); s~lineOut((n * .1 + u["output_tokens"] * .5) / 1000000 job); s~close
    results = ""; do b over d["content"]; if b["type"] == "text" then final = b["text"]; if b["type"] \== "tool_use" then iterate; asked = asked + 1; err = ""
      select case b["name"]
        when "effects_words" then do; q = b["input"]["question"]; if q == .nil then a = .EffectsDoor~words; else a = .EffectsDoor~words(q); end
        when "effects_customer" then do; q = b["input"]["request"]
          if q == .nil | \q~isA(.String) then do; a = .directory~new; a["status"] = 422; a["body"] = '{"error":"INVALID_ARGUMENT","detail":"request must be a string"}'; q = "-"; end
          else a = .EffectsDoor~ask("2026-12-29T15:00:00Z", "customer", q)
          reqs~append(a["status"] || "09"x || q~changeStr("0A"x, " ")~changeStr("0D"x, " ")); if a["status"] = 200 then last = a["body"]; else refused = refused + 1; end
        otherwise do; a = .directory~new; a["status"] = 404; a["body"] = "no such tool"; end; end
      if a["status"] \= 200 then err = ',"is_error":true'; results = results',{"type":"tool_result","tool_use_id":'self~str(b["id"])',"content":'self~str(a["body"])err'}'; end
    msgs = msgs',{"role":"assistant","content":'self~raw(t, "content")'}'; if results == "" then leave; msgs = msgs',{"role":"user","content":['results~substr(2)']}'
  end
  s = .stream~new(w".requests"); s~open("write replace"); do r over reqs; s~lineOut(r); end; s~close; x = self~put(w".last", last); x = self~put(w".final", final); x = self~put(w".talk", msgs)
  st = "NO_ANSWER"; if last \== "" then st = .json~new~fromJson(last)["status"]; log~log(.Log~INFO, job st "calls" calls "tool uses" asked "refused" refused "tokens" tin tout "seconds" time("E")~format(, 1)); x = self~put(w".done", st refused calls tin tout time("E")~format(, 1)); return 0
