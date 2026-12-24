/* try_prompt.rex -- a prompt for a person who tries the rules plugin. Everything goes to
 *  the core as an agent would send it: MCP over TLS. Started by bin/try.sh.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24.
 *  rexx bin/try_prompt.rex WORKDIR */
parse arg w; w = w~strip; p = .TryPrompt~new(w); exit p~run
::requires "json.cls"
::class TryPrompt
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-24"
::method init
  expose w port endpoint
  use strict arg w
  port = self~read(w"/port")~strip; endpoint = "checkPermitted"
::method run
  expose w endpoint
  self~help
  do until self~one(l) == "END"
    call charOut , "rules> "; l = lineIn(); if l == "" then if stream("STDIN", "S") == "NOTREADY" then leave
  end
  say; return 0
/* one command. A fault in it ends the command and not the prompt */
::method one private
  expose endpoint
  use strict arg l
  signal on syntax name broke
  parse var l cmd rest; cmd = cmd~lower; rest = rest~strip
  select
    when cmd == "" then nop
    when wordpos(cmd, "quit exit bye") > 0 then return "END"
    when cmd == "help" then self~help
    when cmd == "ask" then self~ask(rest)
    when cmd == "rules" then self~rules
    when cmd == "rule" then self~rule(rest)
    when cmd == "drop" then do; if self~ok(self~tool("rules.rule_remove", .directory~new~~put("shop", "group")~~put(rest, "rule"))) then self~newRelease; end
    when cmd == "publish" then self~publish(rest)
    when cmd == "holes" then self~holes
    when cmd == "keep" then self~keep(rest)
    when cmd == "cases" then self~cases
    when cmd == "forget" then if self~ok(self~tool("rules.case_remove", .directory~new~~put(endpoint, "endpoint")~~put(rest, "case"))) then say "taken away; its history stays."
    when cmd == "message" then self~message(rest)
    when cmd == "key" then self~key(rest)
    when cmd == "code" then self~code(rest)
    when cmd == "old" then self~old(rest)
    when cmd == "raw" then do; parse var rest t a; if a == "" then a = "{}"; say self~pretty(self~send(t, a)); end
    otherwise say "not a command:" cmd "(help shows them)"
  end
  return ""
broke:
  say "that did not work:" condition("O")~message; return ""
::method help
  expose w port
  say "The endpoint checkPermitted (age, place UK or FR) is in dev, live and prod."
  say
  say '  ask {"age":44,"place":"UK"}         a decision from prod, with its reasons'
  say '  ask {"age":44,"place":"FR"} dev     the same from dev: no rule covers it yet'
  say '  holes                               walk through what the rules leave open'
  say '  rules                               the rules as they stand'
  say '  rule teen if age < 21 and place = "FR" then permitted -> no'
  say '                                      add or change a rule; it goes to dev'
  say '  drop teen                           take a rule out'
  say '  keep adult in the UK {"age":30,"place":"UK"} yes'
  say '                                      an answer that must stay: nothing that breaks it can be published'
  say '  cases                               do they all hold?   forget adult in the UK   takes one away'
  say '  publish                             dev goes to live and prod'
  say '  code python                         code to paste (python javascript php curl oorexx html ai)'
  say '  old python                          a program that compares your old code with the rules (python javascript php oorexx)'
  say '  message Where is my parcel?!       a second endpoint, routeMessage: it asks an LLM two questions'
  say '  key anthropic                       first: your own key of anthropic, openai or xai. It costs real money,'
  say '                                      at most 0.05 USD a question and 0.50 USD a day'
  say '  raw rules.describe {"endpoint":"checkPermitted"}    any tool'
  say '  quit'
  say
  say "To run pasted code, in another terminal:"
  say "  ." w"/env.sh"
  say
::method ask
  expose endpoint
  use strict arg rest
  at = rest~lastPos("}"); if at = 0 then do; say 'write the parameters as JSON, for example: ask {"age":44,"place":"UK"}'; return; end
  a = .directory~new; a["endpoint"] = endpoint; a["parameters"] = rest~left(at); s = rest~substr(at + 1)~strip; if s \== "" then a["stage"] = s
  r = self~tool("rules.call", a); if \self~ok(r) then return
  say r["status"] || ":" self~words(r["result"]); do b over r["because"]; t = b["title"]; if t == .nil then t = b["rule"]; say "  because of" t; end
  do g over self~list(r, "gaps"); say "  no rule covers this case"; leave; end
  do g over self~list(r, "missing"); say "  missing:" g["parameter"]; end
  do g over self~list(r, "invalid"); say "  wrong:" g["field"] g["why"]; end
::method keep
  expose endpoint
  use strict arg rest
  a = rest~pos("{"); b = rest~lastPos("}"); if a < 2 | b = 0 then do; say 'write: keep NAME {"age":30,"place":"UK"} yes'; return; end
  want = .directory~new; want["permitted"] = rest~substr(b + 1)~strip; d = .directory~new; d["endpoint"] = endpoint; d["case"] = rest~left(a - 1)~strip; d["parameters"] = rest~substr(a, b - a + 1); d["result"] = .json~new~toJson(want)
  r = self~tool("rules.case_put", d); if \self~ok(r) then return
  say r["action"] || "." r["says"]; if r["note"] \== .nil then say "  " r["note"]
::method cases
  expose endpoint
  r = self~tool("rules.cases", .directory~new~~put(endpoint, "endpoint")); if \self~ok(r) then return
  say r["count"]~string "kept," r["broken"]~string "broken"; do x over r["cases"]; say "  " x["says"]; end
/* a text goes to routeMessage */
::method message
  use strict arg text
  if text == "" then do; say "write: message and the text of a customer"; return; end
  a = .directory~new; a["endpoint"] = "routeMessage"; d = .directory~new; d["text"] = text; a["parameters"] = .json~new~toJson(d)
  r = self~tool("rules.call", a); if \self~ok(r) then return
  say r["status"] || ":" self~words(r["result"]); do b over r["because"]; say "  because of" b["title"]; end
  do q over self~list(r, "questions"); say "  asked:" self~text(q, "question") "=" self~text(q, "value") "by" self~text(q, "by") || ". " || self~text(q, "why"); end
  do q over self~list(r, "open"); say "  open:" q["ask"] "--" self~text(q, "why"); end
  if .json~new~toJson(r)~pos("no spending limit") > 0 then say "  (here: key anthropic, key openai or key xai does both)"
/* the key goes from the terminal to the form of the node, over TLS and on the standard input of curl */
::method key
  use strict arg provider
  if wordpos(provider, "anthropic openai xai") = 0 then do; say "write: key anthropic, key openai or key xai"; return; end
  call charOut , "your" provider "key (you do not see it)> "; address system "stty -echo 2>/dev/null"; v = lineIn()~strip; address system "stty echo 2>/dev/null"; say
  if v == "" then return
  if v~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.") > 0 then do; say "that is not a key"; return; end
  a = self~form("/keys", "action=store&provider="provider"&percall=0.05&daily=0.50&key="v); if a \== "303" then do; say "the key was not taken (" || a || ")"; return; end
  a = self~form("/questions", "plugin=rules&one=0.05&day=0.50"); if a \== "303" then do; say "the limit was not set (" || a || ")"; return; end
  say "stored in this scratch node until quit: at most 0.05 USD for a question and 0.50 USD a day. Now try: message ..."
::method form
  expose w port
  use strict arg path, body
  site = "https://cornerman.rasenfalcon.com"
  in_ = .array~of('url = "' || site || path || '"', 'connect-to = "cornerman.rasenfalcon.com:443:127.0.0.1:' || port || '"', 'cacert = "' || w || '/tls.crt"', 'header = "cookie:' self~read(w"/cookie")~strip || '"', 'header = "origin:' site || '"', 'data-binary = "' || body || '"', 'silent', 'noproxy = "*"', 'max-time = 60', 'output = "/dev/null"', 'write-out = "%{http_code}"')
  out = .array~new; address system "curl --config -" with input using (in_) output using (out); return out~makeString("L", "")~strip
::method rules
  r = self~tool("rules.groups", .directory~new~~put("shop", "group")); if \self~ok(r) then return
  do y over r["rules"]; v = y["rule"]; t = v["title"]; if t == .nil then t = ""; else t = "   (" || t || ")"; say " " v["id"]~string~left(12) v["rule"]~string || t; end
::method rule
  use strict arg rest
  parse var rest id text; if text == "" then do; say 'write: rule NAME if ... then permitted -> yes'; return; end
  d = .directory~new; d["id"] = id; d["rule"] = text~strip
  if self~ok(self~tool("rules.rule_put", .directory~new~~put("shop", "group")~~put(.json~new~toJson(d), "rule"))) then self~newRelease
::method newRelease
  expose endpoint
  r = self~tool("rules.release", .directory~new~~put(endpoint, "endpoint")); if \self~ok(r) then return
  n = 0; do f over self~list(r, "findings"); n = n + 1; if n > 3 then leave; say "  problem:" strip(self~text(f, "rule")) || ":" self~text(f, "message"); end
  do f over self~list(r, "casesBroken"); say "  broken case:" f["says"]; end
  if \self~yes(r["released"]) then do; say "Nothing was released. Change that rule, or take it out with drop."; return; end
  say "release" r["release"]~string "is in dev. publish brings it to live and prod."
::method publish
  expose endpoint
  use strict arg how
  do to over .array~of("live", "prod")
    a = .directory~new; a["endpoint"] = endpoint; a["to"] = to; if how~lower == "anyway" then a["accept_gaps"] = .JSONBoolean~true
    r = self~tool("rules.promote", a); if \self~ok(r) then do; if how == "" then say "  (holes walks you through it. For a gap that you accept: publish anyway)"; return; end; say to "has release" r["release"]~string
  end
::method holes
  expose endpoint
  skip = ""; done = .false
  do forever
    a = .directory~new; a["endpoint"] = endpoint; if skip \== "" then a["skip"] = skip; r = self~tool("rules.holes", a); if \self~ok(r) then leave
    h = r["hole"]; if h == .nil then do; if skip == "" then say "nothing is open."; else say "nothing else is open."; leave; end
    say; say r["left"]~string "open. This one:" h["says"]; if h["question"] \== h["says"] then say h["question"]; n = 0; do c over h["choices"]; n = n + 1; say "  " n c["says"]; end; say "   s  skip it     q  stop"
    call charOut , "your choice> "; l = lineIn()~strip; if l == "" | l == "q" then leave
    if l == "s" then do; skip = strip(skip h["id"]); iterate; end
    if \l~datatype("W") then do; say "a number, s or q"; iterate; end; if l < 1 | l > n then iterate
    c = h["choices"][l]; f = .directory~new; f["endpoint"] = endpoint; f["hole"] = h["id"]; f["choice"] = c["choice"]
    if self~yes(c["needsValue"]) then do; call charOut , "the value> "; f["value"] = lineIn()~strip; end
    call charOut , "why (enter for none)> "; y = lineIn()~strip; if y \== "" then f["reason"] = y
    r = self~tool("rules.hole_fill", f); if self~ok(r) then do; say "done."; done = .true; end
  end
  if done then self~newRelease
::method old
  expose w endpoint
  use strict arg lang
  if lang == "" then lang = "python"; if lang == "js" then lang = "javascript"
  a = .directory~new; a["endpoint"] = endpoint; a["language"] = lang; r = self~tool("rules.examples", a); if \self~ok(r) then return
  f = w"/paste/" || r["file"]; self~write(f, r["code"]); say; say r["count"] "cases are in" f; do n over r["notes"]; say "Note:" n; end
  say "Put the old rule into old() in that file, then run it in another terminal:"; say "  "word("python3 node php rexx", wordpos(lang, "python javascript php oorexx")) f; say
::method code
  expose w port endpoint
  use strict arg lang
  if lang == "" then lang = "python"; if lang == "js" then lang = "javascript"
  a = .directory~new; a["endpoint"] = endpoint; a["language"] = lang; a["site"] = "https://localhost:"port
  r = self~tool("rules.snippet", a); if \self~ok(r) then return
  say; say r["code"]; say "Where:" r["where"]; do n over r["notes"]; say "Note:" n; end
  k = wordpos(lang, "python javascript php curl oorexx html ai"); f = w"/paste/ask" || word(".py .mjs .php .sh .rex .html .md", k); self~write(f, r["code"]); do y over r["files"]; self~write(w"/paste/" || y["name"], y["text"]); end
  run = word("python3 node php sh rexx - -", k); if run == "php" then run = "php -d curl.cainfo="w"/tls.crt"
  say; say "It is in" f; if run \== "-" then do; say "To run it, in another terminal:"; say "  ." w"/env.sh"; say "  cd" w"/paste"; say "  "run filespec("N", f); end; say

/* ---- the call ---- */
::method tool
  use strict arg name, a
  return self~send(name, .json~new~toJson(a))
::method send
  expose w port
  use strict arg name, args
  at = self~read(w"/token")~strip; self~write(w"/call.json", '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"'name'","arguments":'args'}}')
  in_ = .array~of('url = "https://localhost:'port'/mcp"', 'cacert = "'w'/tls.crt"', 'header = "authorization: Bearer' at'"', 'header = "content-type: application/json"', 'header = "accept: application/json, text/event-stream"', 'header = "mcp-protocol-version: 2025-11-25"', 'data-binary = "@'w'/call.json"', 'silent', 'noproxy = "*"', 'max-time = 60')
  out = .array~new; address system "curl --config -" with input using (in_) output using (out); t = out~makeString("L", "0A"x)
  if t~left(6) == "event:" | t~left(5) == "data:" then do; parse var t "data:" t; end
  d = .json~new~fromJson(t); if d["error"] \== .nil then do; e = .directory~new; e["error"] = d["error"]["message"]; return e; end
  r = d["result"]; c = r["structuredContent"]; if c == .nil then c = .json~new~fromJson(r["content"][1]["text"])
  if self~yes(r["isError"]) then do; e = .directory~new; e["error"] = c["detail"]; if e["error"] == .nil then e["error"] = c["code"]; return e; end
  return c
::method ok
  use strict arg r
  if r["error"] == .nil then return .true
  say "refused:" r["error"]~string; return .false
::method yes
  use strict arg v
  if v == .nil then return .false
  return v~string == 1 | v~string == "true"
::method text
  use strict arg d, n
  if d[n] == .nil then return ""
  return d[n]~string
::method list
  use strict arg r, n
  if r[n] == .nil then return .array~new
  return r[n]
::method words
  use strict arg d
  if d == .nil then return ""
  a = .array~new; do k over d~allIndexes~sort; a~append(k "=" d[k]~string); end; return a~makeString("L", ", ")
::method pretty
  use strict arg d
  return .json~new~toJson(d)
::method read
  use strict arg f
  s = .stream~new(f); if s~open("read") \== "READY:" then return ""; t = s~charIn(1, s~chars); s~close; return t
::method write
  use strict arg f, t
  s = .stream~new(f); s~open("write replace"); s~charOut(t); s~close
