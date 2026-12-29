/* DeskTeach.cls -- Cornerman desktop: the lessons a person taught (CD06, CD07).
 * Asked of the Teach client on this computer over its own local MCP (cornerman-teach mcp, stdio, 2026-07-28), the same
 * door any agent uses: so only approved lessons are seen, by Teach's own rule. Nothing is read behind its back.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "DeskFault.cls"
::requires "json.cls"
::class DeskTeach public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-29"
::attribute program                    -- the cornerman-teach program; "" when it was not found
::attribute state get                  -- UNREAD  READY  MISSING  FAILED
::attribute why get
::attribute lessons get                -- terminal lessons, as directories
::attribute keepOut get                -- directories: path, note, lessonId
::attribute interests get
::attribute cwdKeptOut get
::method init
  expose program state why lessons keepOut interests cwdKeptOut
  use strict arg program = ""
  state = "UNREAD"; why = ""
  lessons = .array~new; keepOut = .array~new; interests = .array~new; cwdKeptOut = .false
/* reads all again; answers .true when Teach answered */
::method read unguarded
  expose program state why lessons keepOut interests cwdKeptOut
  use strict arg folder = ""
  if program == "" then return self~failed("MISSING", "Cornerman Teach was not found on this computer.")
  if \SysIsFile(program) then return self~failed("MISSING", "Cornerman Teach is not at" program)
  ask = .array~new
  args = .directory~new
  if folder \== "" then args["cwd"] = folder
  ask~append(self~request(1, "teach.for", args))
  ask~append(self~request(2, "teach.interests", .directory~new))
  out = .array~new; err = .array~new
  signal on syntax name broken
  line = "'" || program~changeStr("'", "'\''") || "' mcp"
  if .RexxInfo~platform~caselessPos("WINDOWS") > 0 then line = '"' || program || '" mcp'
  address system .DeskStart~line(line) with input using (ask) output using (out) error using (err)
  if rc \= 0 & out~items = 0 then do
    last = "it ended with code" rc
    if err~items > 0 then last = err~lastItem
    p = last~pos("cornerman-teach ")          -- its log's time and level are not for a person
    if p > 0 & last~word(2) == "ERROR" then last = last~substr(p + 16)
    return self~failed("FAILED", "Cornerman Teach did not answer:" last~strip~left(200)~strip)
  end
  a = self~answer(out, 1); b = self~answer(out, 2)
  if a == .nil | b == .nil then return self~failed("FAILED", "Cornerman Teach gave an answer that could not be read.")
  if a["status"] \== "OK" then return self~failed("FAILED", "Cornerman Teach refused:" a["detail"])
  lessons = a["lessons"]; keepOut = a["keepOut"]
  cwdKeptOut = a["cwdIsKeptOut"] \== .nil
  interests = .array~new
  if b["status"] == "OK" then interests = b["interests"]
  state = "READY"; why = ""
  return .true
broken:
  .DeskFault~announce("DeskTeach~read", rc, sigl, condition("O"), condition("D"))
  return self~failed("FAILED", "Cornerman Teach could not be asked:" condition("O")~message)
::method failed private unguarded
  expose state why lessons keepOut interests cwdKeptOut
  use strict arg state, why
  lessons = .array~new; keepOut = .array~new; interests = .array~new; cwdKeptOut = .false
  return .false
::method request private unguarded
  use strict arg id, tool, args
  m = .directory~new
  m["io.modelcontextprotocol/protocolVersion"] = "2026-07-28"
  who = .directory~new; who["name"] = "cornerman-desktop"; who["version"] = "0.1-dev23"
  m["io.modelcontextprotocol/clientInfo"] = who
  m["io.modelcontextprotocol/clientCapabilities"] = .directory~new
  p = .directory~new; p["name"] = tool; p["arguments"] = args; p["_meta"] = m
  r = .directory~new; r["jsonrpc"] = "2.0"; r["id"] = id; r["method"] = "tools/call"; r["params"] = p
  return .JSON~new~toJSON(r)~changeStr("0d"x, "")~changeStr("0a"x, "")
::method answer private unguarded
  use strict arg lines, id
  signal on syntax name unreadable
  do l over lines
    if l~strip~left(1) \== "{" then iterate
    d = .JSON~new~fromJSON(l)
    if d["id"] \= id then iterate
    if d["result"] == .nil then return .nil
    return d["result"]["structuredContent"]
  end
unreadable:
  .DeskFault~announce("DeskTeach~answer", rc, sigl, condition("O"), condition("D"))
  return .nil
/* the rules in words for an agent: a line each */
::method rulesText unguarded
  expose keepOut
  out = .array~new
  do k over keepOut
    l = "- Never go into, read or list" k["path"]
    if k["note"] \== .nil then if k["note"] \== "" then l = l "(the person said:" k["note"]~string~changeStr("0a"x, " ") || ")"
    if \out~hasItem(l) then out~append(l)
  end
  return out~makeString("L", "0a"x)
::requires "DeskStart.cls"
