/* DeskReach.cls -- Cornerman desktop: what an agent may reach while it works for the person (AU04-AU10, REQ-00014829).
 * The agent's program is started with the MCP servers that this app names and none of the person's own, because a tool
 * there that the person once allowed could write. Folders that the person said never to enter are locked for reading
 * where the program has such a lock. What each program can do was found by running it: see QUALIFICATION.md, dev6.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::class DeskReach public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::constant LESSON_TOOLS "teach.for teach.lesson teach.interests teach.report"
::constant DECISION_TOOLS "rules.endpoints rules.describe rules.call rules.snippet"
::constant MOST_CALLS 20
::attribute teachProgram                 -- cornerman-teach, or ""
::attribute lessons                      -- may it look at the lessons?
::attribute decisions                    -- may it ask for decisions?
::attribute denied                       -- folders locked for reading: an array of whole paths
::method init
  use strict arg teachProgram = "", lessons = .false, decisions = .false, denied = (.array~new)
  self~teachProgram = teachProgram; self~denied = denied
  self~lessons = lessons & teachProgram \== ""; self~decisions = .false
  if decisions then self~decisions = self~class~limits(teachProgram)
/* does this Teach keep an agent to the tools that it is given? One before dev18 passes over the words that say so and
 * would let the agent release rules. What cannot be read is taken for an old one. */
::method limits class
  expose teaches
  use strict arg program
  if \var("TEACHES") then teaches = .stringTable~new
  if program == "" then return .false
  if teaches[program] == .nil then do
    out = .array~new; teaches[program] = .false
    signal on syntax name no
    address system self~quoted(program) "version" with input using (.array~new) output using (out) error stem e.
    if out~items > 0 then do
      parse value out[1] with name a "." b "-dev" c .
      if name == "cornerman_teach_client" & datatype(a, "W") & datatype(b, "W") & datatype(c, "W") then teaches[program] = a * 1000 + b > 1 | c >= 18
    end
  end
no:
  return teaches[program]
/* can this program be given our tools at all? Gemini CLI takes servers from its own settings files only */
::method givesTools class
  use strict arg agentId
  return wordPos(agentId, "claude-code codex") > 0
/* does it keep a locked folder locked? .false: the rule is only told to it */
::method locks class
  use strict arg agentId, program = ""
  if agentId == "claude-code" then return .true
  if agentId \== "codex" then return .false
  return self~codexNumber(program) >= 177003       -- the oldest that was tried
::method codexNumber class private
  expose numbers
  use strict arg program
  if \var("NUMBERS") then numbers = .stringTable~new
  if program == "" then return 0
  if numbers[program] == .nil then do
    out = .array~new; numbers[program] = 0
    signal on syntax name no
    address system self~quoted(program) "--version" with input using (.array~new) output using (out) error stem e.
    if out~items > 0 then do
      parse value out[1]~word(out[1]~words) with a "." b "." c "-" .
      if datatype(a, "W") & datatype(b, "W") & datatype(c, "W") then numbers[program] = a * 1000000 + b * 1000 + c
    end
  end
no:
  return numbers[program]
::method quoted class
  use strict arg t
  if .RexxInfo~platform~caselessPos("WINDOWS") > 0 then return '"' || t || '"'
  return "'" || t~changeStr("'", "'\''") || "'"
/* the program's command line, changed */
::method apply
  use strict arg agentId, words
  select case agentId
    when "claude-code" then return self~forClaude(words)
    when "codex" then return self~forCodex(words)
    when "gemini" then return words~copy~~appendAll(.array~of("--allowed-mcp-server-names", "cornerman-allows-none"))
    otherwise return words
  end
/* ---- Claude Code ---- */
::method forClaude private
  use strict arg words
  w = words~copy
  if self~class~knows(w[1], "--restricted") then w~append("--restricted")
  w~append("--strict-mcp-config")
  allow = ""; servers = ""
  if self~lessons then do
    servers = '"lessons":{"command":' || jsonText(self~teachProgram) || ',"args":["mcp"]}'
    do t over self~LESSON_TOOLS~makeArray(" "); allow = allow || ",mcp__lessons__" || t~changeStr(".", "_"); end
  end
  if self~decisions then do
    if servers \== "" then servers = servers || ","
    servers = servers || '"decisions":{"command":' || jsonText(self~teachProgram) || ',"args":' || self~bridgeArgs || '}'
    do t over self~DECISION_TOOLS~makeArray(" "); allow = allow || ",mcp__decisions__" || t~changeStr(".", "_"); end
  end
  if self~denied~items > 0 then do
    rules = ""
    do p over self~denied
      q = p~changeStr("\", "/")
      if q~substr(2, 1) == ":" then q = "/" || q~left(1)~lower || q~substr(3)     -- C:\x is /c/x there
      q = ruleText(q)
      rules = rules || "," || jsonText("Read(/" || q || ")") || "," || jsonText("Read(/" || q || "/**)")
    end
    w~appendAll(.array~of("--settings", '{"permissions":{"deny":[' || rules~substr(2) || ']}}'))
  end
  if servers \== "" then w~appendAll(.array~of("--allowedTools", allow~substr(2), "--mcp-config", '{"mcpServers":{' || servers || '}}'))
  return w
/* does the program's help name an option? asked once for each program */
::method knows class
  expose helps
  use strict arg program, option
  if \var("HELPS") then helps = .stringTable~new
  if helps[program] == .nil then do
    out = .array~new; helps[program] = ""
    signal on syntax name no
    address system self~quoted(program) "--help" with input using (.array~new) output using (out) error stem e.
    helps[program] = out~makeString("L", " ")
  end
no:
  return helps[program]~pos(option) > 0
::method bridgeArgs private
  return '["bridge","--only","' || self~DECISION_TOOLS~changeStr(" ", ",") || '","--calls","' || self~MOST_CALLS || '"]'
/* ---- Codex ---- */
::method forCodex private
  use strict arg words
  w = .array~new; i = 0; at = 0; lock = self~denied~items > 0 & self~class~locks("codex", words[1])
  do while i < words~items
    i = i + 1
    if lock & words[i] == "--sandbox" then do; i = i + 1; iterate; end      -- a named sandbox would switch the profile off
    w~append(words[i])
    if words[i] == "exec" & at = 0 then at = w~items
  end
  add = .array~of("--ignore-user-config")
  do c over codexKept(); add~appendAll(.array~of("-c", c)); end
  if lock then do
    p = ""
    seen = .array~new
    do x over self~denied
      if \SysFileExists(x) then iterate       -- one that is not there cannot be read
      x = realPath(x); if seen~hasItem(x) then iterate       -- Codex will not start with a link locked: what it leads to is locked
      seen~append(x)
      y = x~changeStr("[", "01"x)~changeStr("*", "[*]")~changeStr("?", "[?]")~changeStr("01"x, "[[]")       -- these mean a pattern there
      p = p || "," || jsonText(y) || '="deny"'
      if y \== x then p = p || "," || jsonText(y || "/**") || '="deny"'
    end
    add~appendAll(.array~of("-c", 'default_permissions="cornerman"', "-c", 'permissions.cornerman.extends=":read-only"'))
    if p \== "" then add~appendAll(.array~of("-c", "permissions.cornerman.filesystem={" || p~substr(2) || "}"))
  end
  tail = ',default_tools_approval_mode="approve",tool_timeout_sec=900}'
  if self~lessons then add~appendAll(.array~of("-c", "mcp_servers.lessons={command=" || jsonText(self~teachProgram) || ',args=["mcp"]' || tail))
  if self~decisions then add~appendAll(.array~of("-c", "mcp_servers.decisions={command=" || jsonText(self~teachProgram) || ",args=" || self~bridgeArgs || tail))
  out = w~section(1, at)~~appendAll(add)~~appendAll(w~section(at + 1))
  return out

/* a JSON string, which is a TOML basic string too */
::routine jsonText public
  use strict arg t
  return '"' || t~string~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0a"x, "\n")~changeStr("0d"x, "\r")~changeStr("09"x, "\t") || '"'
/* a path as it is, in a rule that knows * ? [ ] ( ) */
::routine ruleText
  use strict arg t
  do c over "\ * ? [ ] ( ) ! #"~makeArray(" "); if c \== "\" then t = t~changeStr(c, "\" || c); end
  return t
/* the person's own model and provider: these lines of config.toml are kept, and nothing else of it */
::routine codexKept public
  use strict arg file = ""
  out = .array~new
  if file == "" then do
    file = value("CODEX_HOME", , "ENVIRONMENT")
    if file == "" then file = homeFolder() || "/.codex"
    file = file || "/config.toml"
  end
  if \SysIsFile(file) then return out
  s = .stream~new(file); s~open("read shared"); part = ""
  do l over s~arrayIn
    l = l~strip
    if l == "" | l~left(1) == "#" then iterate
    if l~left(1) == "[" then do; part = l~strip("L", "[")~makeArray("]")[1]~strip; iterate; end
    parse var l k "=" v
    k = k~strip; v = v~strip
    if part == "" & wordPos(k, "model model_provider model_reasoning_effort model_reasoning_summary openai_base_url chatgpt_base_url forced_login_method cli_auth_credentials_store") > 0 then out~append(k || "=" || v)
    if part~startsWith("model_providers.") & l~pos('"""') = 0 then if v~left(1) \== "{" | v~right(1) == "}" then out~append(part || "." || k || "=" || v)
  end
  s~close
  return out
::routine homeFolder public
  h = value("HOME", , "ENVIRONMENT"); if h == "" then h = value("USERPROFILE", , "ENVIRONMENT")
  return h
/* a keep-out path as Teach gives it (~/x) as a whole path */
::routine wholePath public
  use strict arg p
  p = p~string
  if p == "~" then return homeFolder()
  if p~left(2) == "~/" | p~left(2) == "~\" then return homeFolder() || "/" || p~substr(3)
  return p
/* where a path leads once its links are followed */
::routine realPath public
  use strict arg p
  if .RexxInfo~platform~caselessPos("WINDOWS") > 0 then return p
  out = .array~new
  signal on syntax name no
  address system "realpath --" .DeskReach~quoted(p) with input using (.array~new) output using (out) error stem e.
  if out~items = 1 then if out[1]~left(1) == "/" then return out[1]
no:
  return p
