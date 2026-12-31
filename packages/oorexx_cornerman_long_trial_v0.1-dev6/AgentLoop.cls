/* AgentLoop.cls -- a model with tools, until it is done. The plugin comes as an adapter with tools (JSON text) and do(name, arguments).
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::requires "TrialLog.cls"
::requires "json.cls"
::class AgentLoop public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-29"
::attribute final get
::attribute calls get
::method init
  expose model folder log conf ledger limit
  use strict arg model, folder
  x = SysMkDir(folder); log = .TrialLogging~new(folder"/progress.log")~loggerFor(self, "RUN"); conf = value("CONVO_KEY_CONF", , "ENVIRONMENT"); ledger = value("LEDGER", , "ENVIRONMENT"); if ledger == "" then ledger = folder"/spent.log"; limit = value("LIMIT_USD", , "ENVIRONMENT"); if limit == "" then limit = 2
::method slurp class
  use strict arg f
  s = .stream~new(f); if s~query("exists") == "" then return ""; s~open("read shared"); t = s~charIn(1, s~chars); s~close; return t
::method put class
  use strict arg f, t
  s = .stream~new(f); s~open("write replace"); s~charOut(t); s~close; return .true
::method str class
  use strict arg t
  t = t~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0A"x, "\n")~changeStr("0D"x, "\r")~changeStr("09"x, "\t"); do i = 0 to 31; c = d2c(i); if t~pos(c) > 0 then t = t~changeStr(c, "\u00"i~d2x(2)); end; return '"'t'"'
/* a value of the answer exactly as it came, so that nothing the model signed is changed */
::method raw class
  use strict arg t, name
  p = t~pos('"'name'":['); if p = 0 then return "[]"; p = p + name~length + 3; depth = 0; inside = .false; i = p
  do while i <= t~length
    c = t~substr(i, 1); if inside then do; if c == "\" then i = i + 1; else if c == '"' then inside = .false; end
    else select case c; when '"' then inside = .true; when "[", "{" then depth = depth + 1; when "]", "}" then do; depth = depth - 1; if depth = 0 then return t~substr(p, i - p + 1); end; otherwise nop; end
    i = i + 1; end
  raise syntax 88.900 array("an answer that does not end")
::method spent private
  expose ledger
  sum = 0; do z over .AgentLoop~slurp(ledger)~makeArray; if z~word(1)~dataType("N") then sum = sum + z~word(1); end; return sum
/* 0 done, 2 the vendor failed, 3 the money is spent */
::method run
  expose model folder log conf ledger limit final calls
  use strict arg job, system, task, adapter
  if model~pos("haiku-5-5") + model~pos("sonnet-5-6") + model~pos("opus-5-6") = 0 then raise syntax 88.900 array("no price is known for the model" model)
  w = folder"/"job; if SysFileExists(w".done") then return 0; L = .AgentLoop; mark = ',"cache_control":{"type":"ephemeral"}'; msgs = '{"role":"user","content":'L~str(task)'}'; last = ""; tools = adapter~tools; calls = .array~new; final = ""; refused = 0; tin = 0; tout = 0; usd = 0; start = time("E"); open = .true
  do turn = 1 to 50 while open
    if self~spent >= limit then do; log~log(.Log~WARN, job "stopped: the limit of" limit "USD is reached"); return 3; end
    m = msgs; if last \== "" then m = m',{"role":"user","content":['last~left(last~length - 1) || mark'}]}'
    x = L~put(w".ask", '{"model":'L~str(model)',"max_tokens":12000,"system":[{"type":"text","text":'L~str(system) || mark'}],"tools":'tools',"messages":['m']}'); ok = .false
    do try = 1 to 6
      out = .array~new; address system 'curl -s --max-time 180 -K "'conf'" -H "anthropic-version: 2023-06-01" -H "content-type: application/json" --data-binary "@'w'.ask" -o "'w'.ans" -w "%{http_code}" https://api.anthropic.com/v1/messages' with output using (out)
      code = out[out~items]; if code == "200" then do; ok = .true; leave; end; log~log(.Log~WARN, job "HTTP" code L~slurp(w".ans")~left(300)); if code~left(1) == "4" & code \== "429" then leave; call SysSleep try * 4; end
    if \ok then return 2
    t = L~slurp(w".ans"); d = .json~new~fromJson(t); u = d["usage"]; a = u["input_tokens"]; b = self~num(u["cache_read_input_tokens"]); c = self~num(u["cache_creation_input_tokens"]); big = 1
    /* US dollars for a million tokens: read, read from cache, written to cache, written. From the vendor's price page, 31 December 2026.
       A model whose price is not here is not run: the limit could not be kept. Rates by model: Claude (Fable 5.2), 2026-12-31 */
    select
      when model~pos("haiku-5-5") > 0 then do; r = .array~of(.1, .01, .125, .5); if a + b + c > 100000 then big = 5; end
      when model~pos("sonnet-5-6") > 0 then r = .array~of(2, .1, 2.5, 10)
      when model~pos("opus-5-6") > 0 then r = .array~of(4, .2, 5, 20)
      otherwise raise syntax 88.900 array("no price is known for the model" model)
    end
    cost = big * (a * r[1] + b * r[2] + c * r[3] + u["output_tokens"] * r[4]) / 1000000; usd = usd + cost; tin = tin + a + b + c; tout = tout + u["output_tokens"]; s = .stream~new(ledger); s~open("write append"); s~lineOut(cost job); s~close
    if last \== "" then msgs = msgs',{"role":"user","content":['last']}'; msgs = msgs',{"role":"assistant","content":'L~raw(t, "content")'}'; last = ""
    do k over d["content"]; if k["type"] == "text" then final = k["text"]; if k["type"] \== "tool_use" then iterate
      r = adapter~do(k["name"], k["input"]); err = ""; if \r[1] then do; refused = refused + 1; err = ',"is_error":true'; end
      calls~append(k["name"] || "09"x || (\r[1]) || "09"x || .json~new~toJson(k["input"])~changeStr("0A"x, " ")~changeStr("0D"x, " ") || "09"x || r[2]~changeStr("0A"x, " ")~changeStr("0D"x, " ")~changeStr("09"x, " "))
      last = last',{"type":"tool_result","tool_use_id":'L~str(k["id"])',"content":'L~str(r[2])err'}'; end
    if last == "" then open = .false; else last = last~substr(2); end
  s = .stream~new(w".calls"); s~open("write replace"); do z over calls; s~lineOut(z); end; s~close; x = L~put(w".final", final)
  log~log(.Log~INFO, job "turns" (turn - 1) "tool uses" calls~items "refused" refused "tokens" tin tout "USD" usd~format(, 4) "seconds" time("E")~format(, 0) word("finished CUT_OFF", 1 + open)); x = L~put(w".done", calls~items refused tin tout usd~format(, 5) time("E")~format(, 1) (turn - 1) open); return 0
::method num private
  use strict arg v
  if v == .nil then return 0; return v
/* the tools of a manifest as the API wants them */
::method toolsOf class
  use strict arg file
  m = .json~new~fromJson(self~slurp(file)); o = ""; do t over m["tools"]; o = o',{"name":'self~str(t["name"]~changeStr(".", "_"))',"description":'self~str(t["title"]". "t["description"])',"input_schema":'.json~new~toJson(t["inputSchema"])'}'; end; return "["o~substr(2)~changeStr("0A"x, " ")"]"
