/* WalkClient.cls -- calls Cornerman as a customer does: programs over /api with a key, setting up over MCP with a token. It uses curl; keys go to it on
 *  standard input, where no process list shows them. Architecture: Tom Dyer. Code: Claude (Opus 5.6); dev3: Claude (Sonnet 5.6), 2026-12-29. */
::requires "json.cls"
::class WalkClient public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-31"
::attribute calls get
::method init
  expose w port calls
  use strict arg w
  port = self~read(w"/port")~strip; calls = .directory~new
/* POST to /api/...: (HTTP status, answer) */
::method api
  expose w port calls
  use strict arg path, d
  who = "cases"; if path~pos("/api/decide/") = 1 then who = "rules"; if path~pos("/api/effects/") = 1 then who = "effects"; if path~pos("/api/sheet") = 1 then who = "sheet"; if path~pos("/api/ground") = 1 then who = "grounds"; x = self~counted(who)
  o = self~curl("https://localhost:"port || path, self~json(d), self~read(w"/key."who)~strip); return .array~of(o[1], .json~new~fromJson(o[2]))
/* a tool over MCP, as an agent calls it */
::method tool
  expose w port
  use strict arg name, args
  who = name~left(name~pos(".") - 1); x = self~counted(who); d = .directory~new; d["name"] = name; d["arguments"] = args; m = .directory~new; m["jsonrpc"] = "2.0"; m["id"] = 1; m["method"] = "tools/call"; m["params"] = d
  o = self~curl("https://localhost:"port"/mcp", self~json(m), self~read(w"/token")~strip); t = o[2]; if t~pos("data:") > 0 & t~left(1) \== "{" then parse var t "data:" t
  a = .json~new~fromJson(t); if a["error"] \== .nil then raise syntax 88.900 array(name":" a["error"]["message"]); r = a["result"]; c = r["structuredContent"]; if c == .nil then c = .json~new~fromJson(r["content"][1]["text"])
  if r["isError"] \== .nil then if r["isError"]~string == 1 then say "     !! refused:" name self~class~json(c); return c
::method counted private
  expose calls
  use strict arg who
  if \calls~hasIndex(who) then calls[who] = 0; calls[who] = calls[who] + 1; return calls[who]
::method json class
  use strict arg d
  return .json~new~toJson(d)~changeStr("0D"x, "")~changeStr("0A"x, " ")
::method json
  use strict arg d
  if d~isA(.String) then return d~changeStr("0A"x, " "); return self~class~json(d)
::method curl private
  expose w
  use strict arg url, body, key
  s = .stream~new(w"/sent.log"); s~open("write append"); s~lineOut(url~substr(url~pos("/", 9)) body); s~close   /* what went to Cornerman, without the key: the folder of the run is there to be read */
  q = '"'; e = body~changeStr("\", "\\")~changeStr(q, "\"q)
  in_ = .array~of("url =" q || url || q, "cacert =" q || w"/tls.crt" || q, "header =" q"authorization: Bearer" key || q, "header =" q"content-type: application/json"q, "header =" q"accept: application/json, text/event-stream"q, "header =" q"mcp-protocol-version: 2025-11-25"q, "data-binary =" q || e || q, "silent", "noproxy =" q"*"q, "max-time = 60", "write-out =" q"\n%{http_code}"q)
  out = .array~new; address system "curl --config -" with input using (in_) output using (out); if rc \= 0 | out~items < 2 then raise syntax 88.900 array("no answer: curl ended with" rc); return .array~of(out[out~items], out~section(1, out~items - 1)~makeString("L", "0A"x))
/* the clock of this one core, and its book */
::method setClock
  expose w
  use strict arg t
  s = .stream~new(w"/clock.new"); s~open("write replace"); s~charOut(t); s~close; address system "mv" w"/clock.new" w"/clock"; do i = 1 to 400 until self~read(w"/set") == t; call SysSleep .05; end; if i > 400 then raise syntax 88.900 array("the clock was not set"); return t
::method book
  expose w
  call SysFileDelete w"/counted"; x = lineOut(w"/count", "please"); x = stream(w"/count", "C", "CLOSE"); do i = 1 to 400 until SysFileExists(w"/counted"); call SysSleep .05; end
  d = .directory~new; do t over self~read(w"/counted")~makeArray; if t~words = 2 then d[t~word(1)] = t~word(2); end; return d
::method read
  use strict arg f
  s = .stream~new(f); if s~query("exists") == "" then return ""; s~open("read shared"); t = s~charIn(1, s~chars); s~close; return t
