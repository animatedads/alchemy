/* trial_mcp.rex -- the trial's MCP server on standard input and output: the lab, and with NOTES the unchanged branches plugin.
 * rexx trial_mcp.rex PLAIN|NOTES SEED REPORTFILE       Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026. */
parse arg arm seed file
lab = .Lab~new(seed); plug = .CmBranchesSurface~new(.TrialContext~new); used = 0; refused = 0; start = time("S")
parse source . . me; here = filespec("location", me)
s = .stream~new(here"cornerman.plugin.json"); s~open("read"); m = .JSON~new~fromJSON(s~charIn(1, s~chars)); s~close
how = .directory~new; list = '{"name":"lab_go","description":"Goes one way through the building and says what is there, or which door stops you and what it needs. Things you find stay with you.","inputSchema":{"type":"object","additionalProperties":false,"properties":{"way":{"type":"string","description":"wing, or wing/room, or wing/room/cupboard. Empty: the wings"}},"required":["way"]}}'
if arm == "NOTES" then do t over m["tools"]
  n = t["name"]~string~changeStr(".", "_"); how[n] = t["method"]~string
  list = list || ',{"name":"' || n || '","description":' || line_(t["description"]) || ',"inputSchema":' || line_(t["inputSchema"]) || "}"
end
signal on notready name over           -- lines() is 0 on a pipe while nothing waits, so the end is told by NOTREADY
do forever
  l = linein(); if l~strip == "" then iterate
  q = .JSON~new~fromJSON(l); if q["id"] == .nil then iterate
  id = line_(q["id"]); w = q["method"]~string
  select case w
    when "initialize" then do
      v = "2025-06-18"; if q["params"]["protocolVersion"] \== .nil then v = q["params"]["protocolVersion"]
      call out '{"jsonrpc":"2.0","id":' || id || ',"result":{"protocolVersion":"' || v || '","capabilities":{"tools":{}},"serverInfo":{"name":"trial","version":"1"}}}'
    end
    when "tools/list" then call out '{"jsonrpc":"2.0","id":' || id || ',"result":{"tools":[' || list || ']}}'
    when "ping" then call out '{"jsonrpc":"2.0","id":' || id || ',"result":{}}'
    when "tools/call" then do
      n = q["params"]["name"]~string; a = q["params"]["arguments"]; if a == .nil then a = .directory~new
      if n == "lab_go" then do
        if a["way"] == .nil then r = "BAD give the way."; else r = lab~go(a["way"]~string)
        parse var r k r; call answer id, r, k == "BAD"
      end
      else if how[n] == .nil then call answer id, "no such tool:" n, .true
      else do
        used = used + 1; why = asked(m, n, a)
        if why \== "" then do; refused = refused + 1; call answer id, '{"code":"INVALID_ARGUMENT","detail":' || line_(.JsonString~new(why)) || '}', .true; end
        else do; x = plug~run(how[n], a); if x[1] == "NO" then refused = refused + 1; call answer id, x[2], x[1] == "NO"; end
      end
      call SysFileDelete file; call lineout file, "tries=" || lab~tries "again=" || lab~repeats "solved=" || lab~solved "code=" || lab~code "notes=" || used "refused=" || refused; call lineout file
    end
    otherwise call out '{"jsonrpc":"2.0","id":' || id || ',"error":{"code":-32601,"message":"not here"}}'
  end
end
over: exit
asked: procedure                         -- what the core checks before the plugin sees it: names, needed ones, lists, lengths
  use arg m, n, a
  do t over m["tools"]; if t["name"]~string~changeStr(".", "_") == n then leave; end
  p = t["inputSchema"]["properties"]
  do k over a~allIndexes
    if p[k] == .nil then return "unknown argument:" k
    if p[k]["enum"] \== .nil then do; hit = .false; do e over p[k]["enum"]; if e~string == a[k]~string then hit = .true; end; if \hit then return k "is not one of the allowed values"; end
    if p[k]["maxLength"] \== .nil then if a[k]~string~length > p[k]["maxLength"] then return k "is too long"
  end
  do k over t["inputSchema"]["required"]; if a[k~string] == .nil then return "missing required argument:" k; end
  do k over a~allIndexes; v = a[k]; if \v~isA(.JsonBoolean) then a[k] = v~string; else a[k] = .CmJsonBool~new(v~value); end
  return ""
answer: procedure
  use arg id, text, bad
  call out '{"jsonrpc":"2.0","id":' || id || ',"result":{"content":[{"type":"text","text":' || line_(.JsonString~new(text)) || '}],"isError":' || word("false true", bad + 1) || '}}'
  return
out: procedure
  .stdout~lineout(arg(1)); .stdout~flush
  return
line_: procedure
  return .JSON~new~toJSON(arg(1))~changeStr("0a"x, "")~changeStr("0d"x, "")
::requires "Lab.cls"
::requires "CmBranchesSurface.cls"
::requires "json.cls"
