/* DeskReach.cls -- Cornerman desktop: what an agent may reach while it works for the person (AU04-AU10, REQ-00014829).
 * The agent's program is started with the MCP servers that this app names and none of the person's own, because a tool
 * there that the person once allowed could write. Folders that the person said never to enter are locked for reading
 * where the program has such a lock. What each program can do was found by running it: see QUALIFICATION.md, dev6.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::class DeskReach public
::constant module_version "0.1-dev29"
::constant module_lastChanged "2026-12-29"
::constant LESSON_TOOLS "teach.for teach.lesson teach.interests teach.report"
::constant DECISION_TOOLS "rules.endpoints rules.describe rules.call rules.snippet rules.groups rules.endpoint_get rules.coverage rules.holes rules.impact rules.check rules.examples"      -- none writes: a rule is put in by the person (DeskPut.cls)
::constant READY_TOOLS "effects.words effects.customer effects.reputation effects.legal effects.security effects.intervention vat.sale vat.digital vat.invoice vat.rules cases.words cases.policies cases.find cases.next cases.get cases.due cases.reminders brand.guide brand.list brand.read brand.brief brand.check sheet.words sheet.sheets sheet.read sheet.policy grounds.words grounds.weigh grounds.revise grounds.compare grounds.matters grounds.matter"
::constant HOLD_TOOLS "hold.check hold.reframe opinion.prepare"
::constant BRANCH_TOOLS "branches.start branches.list branches.show branches.add branches.change branches.choose"      -- not branches.forget: deleting is the person's
::constant BROWSER_TOOLS "browser.fetch browser.show browser.read browser.click browser.type browser.choose browser.submit browser.back browser.close browser.result"      -- none of them says yes: that is the person's, on Cornerman's own page
::constant TASK_TOOLS "task.propose task.list task.show task.claim task.submit task.check bench.engines bench.sessions bench.source bench.open bench.run bench.step bench.breakpoint bench.fault bench.rollback bench.explore bench.state bench.memory bench.changes bench.why bench.compare bench.close"      -- a plan is sealed by the person, on Cornerman's own page
::constant MOST_CALLS 20
::constant MOST_WORK 100
::constant MOST_PAGES 60
::constant MOST_NOTES 60
::attribute teachProgram                 -- cornerman-teach, or ""
::attribute lessons                      -- may it look at the lessons?
::attribute decisions                    -- may it ask for decisions?
::attribute hold                         -- may it test its answers with Sleeper Hold?
::attribute branches                     -- may it use thought branches?
::attribute browser                      -- may it open web pages through Cornerman?
::attribute tasks                        -- may it work on testable jobs, with the bench?
::constant CAGE_TOOLS "cage.kinds cage.designs cage.open cage.read cage.place cage.wire cage.unwire cage.vlan cage.change cage.pair cage.remove cage.write cage.undo cage.start cage.state cage.type cage.screen cage.key cage.break cage.rewind cage.stop"      -- all but cage.delete
::constant MOST_CAGE 80
::attribute cage                         -- may it build and work in networks of Steel Cage?
::attribute ready                        -- may it ask the questions about VAT and effects?
::attribute readyTools                   -- those of them that this Cornerman has
::attribute confirmBy                    -- does this Cornerman let the app, not the agent, show where to confirm? (core dev39)
::attribute session                      -- the name of that question at Cornerman
::attribute denied                       -- folders locked for reading: an array of whole paths
::method init
  use strict arg teachProgram = "", lessons = .false, decisions = .false, denied = (.array~new), hold = .false, session = "desk", branches = .false, browser = .false, tasks = .false, ready = .false, cage = .false
  self~teachProgram = teachProgram; self~denied = denied
  self~lessons = lessons & teachProgram \== ""; self~decisions = .false
  if decisions then self~decisions = self~class~limits(teachProgram)
  self~hold = .false; self~session = session; self~branches = .false; self~confirmBy = .false
  if branches then self~branches = self~class~limits(teachProgram)
  self~tasks = .false; if tasks then self~tasks = self~class~limits(teachProgram)
  self~cage = .false; if cage then self~cage = self~class~limits(teachProgram)
  self~readyTools = self~READY_TOOLS; self~ready = .false; if ready then self~ready = self~class~limits(teachProgram)
  self~browser = .false; if browser then self~browser = self~class~limits(teachProgram)
  if hold then self~hold = self~class~limits(teachProgram)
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
    address system .DeskStart~line(self~quoted(program) "version") with input using (.array~new) output using (out) error stem e.
    if out~items > 0 then do
      parse value out[1] with name a "." b "-dev" c .
      if name == "cornerman_teach_client" & datatype(a, "W") & datatype(b, "W") & datatype(c, "W") then teaches[program] = a * 1000 + b > 1 | c >= 18
    end
  end
no:
  .DeskFault~announce("DeskReach~limits", rc, sigl, condition("O"), condition("D"))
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
    address system .DeskStart~line(self~quoted(program) "--version") with input using (.array~new) output using (out) error stem e.
    if out~items > 0 then do
      parse value out[1]~word(out[1]~words) with a "." b "." c "-" .
      if datatype(a, "W") & datatype(b, "W") & datatype(c, "W") then numbers[program] = a * 1000000 + b * 1000 + c
    end
  end
no:
  .DeskFault~announce("DeskReach~codexNumber", rc, sigl, condition("O"), condition("D"))
  return numbers[program]
::method quoted class
  use strict arg t
  if .RexxInfo~platform~caselessPos("WINDOWS") > 0 then return '"' || t || '"'
  return "'" || t~changeStr("'", "'\''") || "'"
/* asks the person's Cornerman what it offers now, and gives up what is not there: an agent must not be promised a tool
 * that does not answer, and Codex would not start at all. Answers what was given up, in words, or "". May take seconds. */
::method settle
  if \self~decisions & \self~hold & \self~branches & \self~browser & \self~tasks & \self~ready & \self~cage then return ""
  out = .array~new; t = ""
  signal on syntax name lost
  give = .array~of('{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"cornerman-desktop","version":"' || self~module_version || '"}}}',,
    '{"jsonrpc":"2.0","method":"notifications/initialized"}', '{"jsonrpc":"2.0","id":2,"method":"tools/list"}')
  address system .DeskStart~line(self~class~quoted(self~teachProgram) "bridge") with input using (give) output using (out) error stem e.
  t = out~makeString("L", " ")~space(0)
lost:
  .DeskFault~announce("DeskReach~settle", rc, sigl, condition("O"), condition("D"))
  if t~pos('"name":"') = 0 then why = "Your Cornerman cannot be reached, or your sign-in there has ended:"
  else why = "Your Cornerman does not offer everything that is switched on:"
  gone = ""
  if self~decisions & t~pos('"name":"rules.call"') = 0 then do; self~decisions = .false; gone = "your decisions"; end
  if self~hold & t~pos('"name":"hold.check"') = 0 then do; self~hold = .false; if gone \== "" then gone = gone "and"; gone = strip(gone "Sleeper Hold"); end
  if self~branches & t~pos('"name":"branches.show"') = 0 then do; self~branches = .false; if gone \== "" then gone = gone "and"; gone = strip(gone "thought branches"); end
  if self~cage & t~pos('"name":"cage.read"') = 0 then do; self~cage = .false; if gone \== "" then gone = gone "and"; gone = strip(gone "Steel Cage"); end
  if self~browser & t~pos('"name":"browser.fetch"') = 0 then do; self~browser = .false; if gone \== "" then gone = gone "and"; gone = strip(gone "the web browser"); end
  if self~tasks & t~pos('"name":"task.show"') = 0 then do; self~tasks = .false; if gone \== "" then gone = gone "and"; gone = strip(gone "tasks"); end
  if self~ready then do
    have = ""; do x over self~READY_TOOLS~makeArray(" "); if t~pos('"name":"' || x || '"') > 0 then have = have x; end
    self~readyTools = have~strip
    if have == "" then do; self~ready = .false; if gone \== "" then gone = gone "and"; gone = strip(gone "VAT, effects, cases, brands and matters"); end
  end
  self~confirmBy = self~hold & t~pos('"confirmBy"') > 0
  if gone == "" then return ""
  return why "the agent works without" gone || "."
/* the program's command line, changed */
::method apply
  use strict arg agentId, words
  select case agentId
    when "claude-code" then return self~forClaude(words)
    when "codex" then return self~forCodex(words)
    when "gemini" then do
      w = words~copy~~appendAll(.array~of("--allowed-mcp-server-names", "cornerman-allows-none"))
      f = here() || "gemini-no-web.toml"        -- its maker's web search, which would go past the switch "Web browser"
      if self~class~knows(w[1], "--admin-policy") then if SysFileExists(f) then w~appendAll(.array~of("--admin-policy", f))
      return w
    end
    otherwise return words
  end
/* ---- Claude Code ---- */
::method forClaude private
  use strict arg words
  w = words~copy
  if self~class~knows(w[1], "--restricted") then w~append("--restricted")
  w~append("--strict-mcp-config")
  allow = ""; servers = ""
  do s over self~servers
    servers = servers || "," || jsonText(s[1]) || ':{"command":' || jsonText(self~teachProgram) || ',"args":' || s[2] || '}'
    do x over s[3]~makeArray(" "); allow = allow || ",mcp__" || s[1] || "__" || x~changeStr(".", "_"); end
  end
  /* the person chose a model: a message that its maker's safeguards flag is not run again on another one (dev12) */
  keep = ""; if w~hasItem("--model") then keep = '"switchModelsOnFlag":false'
  rules = ""
  if self~denied~items > 0 then do
    do p over self~denied
      q = p~changeStr("\", "/")
      if q~substr(2, 1) == ":" then q = "/" || q~left(1)~lower || q~substr(3)     -- C:\x is /c/x there
      q = ruleText(q)
      rules = rules || "," || jsonText("Read(/" || q || ")") || "," || jsonText("Read(/" || q || "/**)")
    end
    rules = '"permissions":{"deny":[' || rules~substr(2) || ']}'
    if keep \== "" then keep = "," || keep
  end
  if rules || keep \== "" then w~appendAll(.array~of("--settings", "{" || rules || keep || "}"))
  if servers \== "" then w~appendAll(.array~of("--allowedTools", allow~substr(2), "--mcp-config", '{"mcpServers":{' || servers~substr(2) || '}}'))
  return w
/* does the program's help name an option? asked once for each program */
::method knows class
  expose helps
  use strict arg program, option
  if \var("HELPS") then helps = .stringTable~new
  if helps[program] == .nil then do
    out = .array~new; helps[program] = ""
    signal on syntax name no
    address system .DeskStart~line(self~quoted(program) "--help") with input using (.array~new) output using (out) error stem e.
    helps[program] = out~makeString("L", " ")
  end
no:
  .DeskFault~announce("DeskReach~knows", rc, sigl, condition("O"), condition("D"))
  return helps[program]~pos(option) > 0
/* the servers that it is given: .array(name, arguments as JSON, tools) */
::method servers private
  out = .array~new
  if self~lessons then out~append(.array~of("lessons", '["mcp"]', self~LESSON_TOOLS))
  if self~decisions then out~append(.array~of("decisions", self~bridgeArgs(self~DECISION_TOOLS), self~DECISION_TOOLS))
  if self~hold then out~append(.array~of("hold", self~bridgeArgs(self~HOLD_TOOLS), self~HOLD_TOOLS))
  if self~branches then out~append(.array~of("branches", self~bridgeArgs(self~BRANCH_TOOLS, self~MOST_NOTES), self~BRANCH_TOOLS))
  if self~browser then out~append(.array~of("browser", self~bridgeArgs(self~BROWSER_TOOLS, self~MOST_PAGES), self~BROWSER_TOOLS))
  if self~cage then out~append(.array~of("cage", self~bridgeArgs(self~CAGE_TOOLS, self~MOST_CAGE), self~CAGE_TOOLS))
  if self~ready then out~append(.array~of("ready", self~bridgeArgs(self~readyTools), self~readyTools))
  if self~tasks then out~append(.array~of("tasks", self~bridgeArgs(self~TASK_TOOLS, self~MOST_WORK), self~TASK_TOOLS))
  return out
::method bridgeArgs private
  use strict arg tools, most = (self~MOST_CALLS)
  return '["bridge","--only","' || tools~changeStr(" ", ",") || '","--calls","' || most || '"]'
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
  add~appendAll(.array~of("-c", 'web_search="disabled"'))       -- Codex searches the web by itself unless told not to: the switch of the browser decides here (SG08)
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
  tail = ',default_tools_approval_mode="approve",tool_timeout_sec=900,required=true,startup_timeout_sec=30}'
  do s over self~servers; add~appendAll(.array~of("-c", "mcp_servers." || s[1] || "={command=" || jsonText(self~teachProgram) || ",args=" || s[2] || tail)); end
  out = w~section(1, at)~~appendAll(add)~~appendAll(w~section(at + 1))
  return out

/* a JSON string, which is a TOML basic string too */
::routine here                           -- the folder of this file
  parse source . . me
  return filespec("location", me)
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
  address system .DeskStart~line("realpath --" .DeskReach~quoted(p)) with input using (.array~new) output using (out) error stem e.
  if out~items = 1 then if out[1]~left(1) == "/" then return out[1]
no:
  .DeskFault~announce("DeskReach~realPath", rc, sigl, condition("O"), condition("D"))
  return p
::requires "DeskFault.cls"
::requires "DeskStart.cls"
