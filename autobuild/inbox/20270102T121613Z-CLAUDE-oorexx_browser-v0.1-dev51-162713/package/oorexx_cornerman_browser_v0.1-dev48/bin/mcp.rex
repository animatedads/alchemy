/* mcp.rex - the browser as a local MCP server over stdio, without Cornerman.
   Architecture: Tom Dyer. First version: Muse (Muse Spark 1.3), 22 Dec 2026.
   This version: Claude (Opus 5.6), 23 Dec 2026, lane cornerman-browser.
   rexx mcp.rex RULESFILE SPOOL
   Approvals are given with bin/approve.rex SPOOL, never over MCP. A program
   that has a shell on the same computer could run that command too: where
   that matters, use Cornerman and its host.                              */
parse arg rulesFile spool .
if spool == "" then do
  .stderr~lineout("rexx mcp.rex RULESFILE SPOOL")
  exit 2
end
rules = .SessionRules~fromFile(rulesFile)
if rules~problem \== "" then do
  .stderr~lineout("the rules file is refused:" rules~problem)
  exit 2
end
dir = spool || "/local.stdio"
do part over .array~of("pending", "decided")
  if \.BrowserFiles~makeDir(dir || "/" || part) then do
    .stderr~lineout("cannot make" dir)
    exit 2
  end
end
do part over .array~of("pending", "decided")
  do old over .BrowserFiles~list(dir || "/" || part, "")
    .BrowserFiles~remove(dir || "/" || part || "/" || old)
  end
end
settings = .ProxySettings~forRules(rules)
if settings~identityHash \== .nil~identityHash then do
  settings~installKeys
  if settings~problem \== "" then do
    .stderr~lineout("the proxy cannot be used:" settings~problem)
    exit 2
  end
end
session = .BrowserSession~new(rules, .BrowserLog~new(dir || "/browser.log"), .TransportChoice~make(rules, settings, .RexxmasBrowser~userAgent))
server = .StdioServer~new(session, dir)
signal on notready name ended
do forever
  line = .stdin~lineIn
  if line~strip == "" then iterate
  reply = server~handle(line)
  if reply \== "" then .stdout~~lineOut(reply)~flush
end
ended:
session~close
exit 0

::class StdioServer
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-23"
::constant VERSIONS "2025-11-25 2025-06-18 2025-03-26 2024-11-05"
::method init
  expose session dir
  use strict arg session, dir

::method handle
  use strict arg line
  if line~length > 1000000 then return self~error(.nil, -32600, "the message is too long")
  signal on syntax name unreadable
  m = .JsonText~read(line)
  signal off syntax
  if \m~isA(.Directory) then return self~error(.nil, -32600, "not a request")
  if \m~hasIndex("method") then return ""
  if \m~hasIndex("id") then return ""                       /* a notification */
  id = m["id"]
  params = .directory~new
  if m~hasIndex("params") then if m["params"]~isA(.Directory) then params = m["params"]
  signal on syntax name broken
  select
    when m["method"] == "initialize" then do
      wanted = params["protocolVersion"]
      if wanted~identityHash == .nil~identityHash then wanted = ""
      if self~VERSIONS~wordPos(wanted~string) = 0 then wanted = self~VERSIONS~word(1)
      r = .directory~new
      r["protocolVersion"] = wanted~string
      tools = .directory~new
      r["capabilities"] = .directory~new
      r["capabilities"]["tools"] = tools
      s = .directory~new
      s["name"] = "oorexx-browser"
      s["version"] = .BrowserSession~module_version
      r["serverInfo"] = s
      r["instructions"] = .BrowserTools~INSTRUCTIONS
      return self~result(id, r)
    end
    when m["method"] == "ping" then return self~result(id, .directory~new)
    when m["method"] == "tools/list" then do
      r = .directory~new
      r["tools"] = .BrowserTools~list
      return self~result(id, r)
    end
    when m["method"] == "tools/call" then return self~result(id, self~call(params))
    otherwise return self~error(id, -32601, "no such method")
  end
  unreadable:
  return self~error(.nil, -32700, condition("O")["ADDITIONAL"][1]~string)
  broken:
  return self~error(id, -32603, "the server failed on this request")

::method call private
  expose session
  use strict arg params
  name = params["name"]
  args = .directory~new
  if params~hasIndex("arguments") then if params["arguments"]~isA(.Directory) then args = params["arguments"]
  why = .BrowserTools~problem(name, args)
  self~decisions
  if why \== "" then do
    answer = .directory~new
    answer["ok"] = .JsonFlag~false
    answer["code"] = "INVALID_ARGUMENT"
    answer["detail"] = why
  end
  else answer = session~perform(name~substr(9), args)
  self~showPending
  r = .directory~new
  part = .directory~new
  part["type"] = "text"
  part["text"] = .JsonText~write(answer)
  r["content"] = .array~of(part)
  r["structuredContent"] = answer
  r["isError"] = .JsonFlag~of(\answer["ok"]~value)
  return r

::method decisions private
  expose session dir
  do id over .BrowserFiles~list(dir || "/decided", "")
    if id~right(4) == ".tmp" then iterate
    word = .BrowserFiles~read(dir || "/decided/" || id)~strip
    .BrowserFiles~remove(dir || "/decided/" || id)
    if word == "yes" then dummy = session~approve(id)
    else dummy = session~refuse(id)
  end

::method showPending private
  expose session dir
  do old over .BrowserFiles~list(dir || "/pending", ".json")
    .BrowserFiles~remove(dir || "/pending/" || old)
  end
  do p over session~pending
    .BrowserFiles~write(dir || "/pending/" || p["id"] || ".json", .JsonText~write(p))
  end

::method result private
  use strict arg id, r
  d = .directory~new
  d["jsonrpc"] = "2.0"
  d["id"] = id
  d["result"] = r
  return .JsonText~write(d)
::method error private
  use strict arg id, code, text
  e = .directory~new
  e["code"] = .JsonText~number(code)
  e["message"] = text
  d = .directory~new
  d["jsonrpc"] = "2.0"
  d["id"] = id
  d["error"] = e
  return .JsonText~write(d)

::requires "TransportChoice.cls"
::requires "BrowserSession.cls"
::requires "BrowserTools.cls"
::requires "BrowserFiles.cls"
::requires "BrowserLog.cls"
