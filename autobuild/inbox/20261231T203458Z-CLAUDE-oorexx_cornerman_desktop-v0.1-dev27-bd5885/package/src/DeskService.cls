/* DeskService.cls -- Cornerman desktop: the person's own Cornerman, through the bridge of Cornerman Teach (dev16 or
 * later). This class holds no token and no key: signing in is done by "cornerman-teach signin" on Cornerman's own page,
 * and every question goes through "cornerman-teach bridge", the same door any agent uses. The rules, the rights and the
 * usage are Cornerman's. Everything that may take time runs beside the window and is told to the listener.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "DeskFault.cls"
::requires "json.cls"
::class DeskService public
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-29"
::constant USUAL "https://cornerman.rasenfalcon.com"
::attribute program                    -- the cornerman-teach program; "" when it was not found
::attribute listener                   -- told by serviceChanged
::attribute log                        -- a DeskLog, or .nil
::attribute state get                  -- UNREAD  MISSING  OLD  OUT  WAITING  IN  LEAVING  TROUBLE
::attribute why get                    -- in words, for TROUBLE and for a sign-in that did not come about
::attribute site get                   -- https://...
::attribute pageAddress get            -- while WAITING: Cornerman's page
::method init
  expose left usage usageState asking program state why site pageAddress ca home pid turn listener log
  use strict arg program, home, site = "", ca = ""
  state = "UNREAD"; why = ""; pageAddress = ""; pid = 0; turn = 0; listener = .nil; left = ""; usage = .nil; usageState = "UNREAD"; asking = .false; log = .nil
  if site == "" then site = self~USUAL
::method host unguarded
  expose site
  return site~substr(9)
/* ---- the sign-in ---- */
::method readState unguarded           -- is this computer signed in? Nothing is asked of the network
  expose program state why site
  if program == "" then do; state = "MISSING"; return .false; end
  if \SysIsFile(program) then do; state = "MISSING"; return .false; end
  a = self~said("account", .array~new)
  d = self~object(a[1]~lastItem)
  select
    when d == .nil then state = "OLD"        -- a Teach before dev16 answers with its usage line
    when d["status"] == "SIGNED_IN" then do; state = "IN"; site = d["endpoint"]~string; end
    when d["status"] == "NOT_SIGNED_IN" then state = "OUT"
    otherwise do; state = "TROUBLE"; why = "The sign-in on this computer could not be read."; end
  end
  return state == "IN"
::method signIn unguarded              -- returns at once; the listener hears of the page and of the end
  expose state why pageAddress turn home left
  if wordPos(state, "OUT TROUBLE IN") = 0 then return .false
  state = "WAITING"; why = ""; pageAddress = ""; left = ""
  turn = turn + 1
  if \SysIsFileDirectory(home) then do
    call SysMkDir home
    if .RexxInfo~platform~caselessPos("WINDOWS") = 0 then address system "chmod 700" self~quoted(home)
  end
  self~~signInBeside(turn)
  return .true
::method signInBeside private unguarded
  expose program site ca home state why pageAddress pid turn
  use strict arg mine
  reply
  signal on syntax name broken
  out = home"/signin.out"; pf = home"/signin.pid"
  do f over out, pf; call SysFileDelete f; end
  line = self~quoted(program) "signin" self~quoted(site)
  if ca \== "" then line = line "--ca" self~quoted(ca)
  if .RexxInfo~platform~caselessPos("WINDOWS") = 0 then line = "umask 077; echo $$ >" self~quoted(pf) || "; exec" .DeskStart~before || line
  self~watchPage(mine, out)
  address system line ">" self~quoted(out) with error stem gone.
  if turn \= mine then return             -- stopped by the person, who has gone on
  d = .nil
  do l over self~fileLines(out); x = self~object(l); if x \== .nil then d = x; end
  call SysFileDelete out; call SysFileDelete pf
  pid = 0; pageAddress = ""
  if d == .nil then do; state = "OUT"; why = "The sign-in ended without an answer."; end
  else if d["status"] == "SIGNED_IN" then do; state = "IN"; site = d["endpoint"]~string; why = ""; end
  else do; state = "OUT"; why = d["says"]; if why == .nil then why = "The sign-in did not come about."; why = why~string; end
  self~tell("SIGNIN")
  return
broken:
  .DeskFault~announce("DeskService~signInBeside", rc, sigl, condition("O"), condition("D"))
  if turn = mine then do; state = "OUT"; why = "Cornerman Teach could not be started:" condition("O")~message; self~tell("SIGNIN"); end
::method watchPage private unguarded   -- the page's address, as soon as Teach has it
  expose state pageAddress pid home turn
  use strict arg mine, out
  reply
  do 240 while turn = mine & state == "WAITING"
    call SysSleep 0.25
    lines = self~fileLines(out)
    if lines~items = 0 then iterate
    d = self~object(lines[1])
    if d == .nil then iterate
    if d["status"] \== "OPEN" then return
    p = self~fileLines(home"/signin.pid")
    if p~items > 0 then if datatype(p[1]~strip, "W") then pid = p[1]~strip
    pageAddress = d["address"]~string
    self~tell("PAGE")
    return
  end
::method stopWaiting unguarded
  expose state why pid turn pageAddress home
  if state \== "WAITING" then return
  turn = turn + 1
  if pid > 1 then address system "kill" pid with output stem o. error stem e.
  pid = 0; pageAddress = ""
  call SysFileDelete home"/signin.out"; call SysFileDelete home"/signin.pid"
  self~readState
  why = "The sign-in was stopped. Nothing was changed."
/* Teach dev19 ends the access at Cornerman too (core dev37); that may take seconds, so it runs beside the window */
::attribute left get                   -- after a sign-out: "ENDED", "CAN_END" by the person, "NOT_ENDED", or ""
::method signOut unguarded
  expose turn why usage usageState state left
  if state \== "IN" then return .false
  turn = turn + 1; state = "LEAVING"; left = ""
  reply .true
  signal on syntax name broken
  a = self~said("signout", .array~new)
  usage = .nil; usageState = "UNREAD"
  d = self~object(a[1]~lastItem)
  if d \== .nil then do; left = "NOT_ENDED"; if d["atCornerman"]~string == "ENDED" then left = "ENDED"; end      -- before the state: whoever sees that it is over sees this too
  self~readState
  if state \== "OUT" then left = ""                             -- it is still signed in: the page shows that
  else if d == .nil then why = "Signed out."
  else do
    if left \== "ENDED" then if d["code"] \== .nil & d["code"]~string \== "TOO_OLD" then left = "CAN_END"       -- on its page, which an older core has not
    if d["atCornerman"] == .nil then why = "Signed out on this computer. Your Cornerman Teach is older than dev19, so Cornerman was not told: the access there ends by itself after 30 days without use, or on its page Connected programs."
    else why = d["says"]~string
  end
  self~tell("SIGNOUT")
  return
broken:
  .DeskFault~announce("DeskService~signOut", rc, sigl, condition("O"), condition("D"))
  self~readState; why = "It is not certain that you were signed out:" condition("O")~message
  self~tell("SIGNOUT")
/* ---- questions ---- */
/* calls: an array of .array(tool, arguments); the listener's serviceCame(tag, answers) hears the answers, in the same
   order, each a directory: OK, DATA, CODE, WORDS. */
::method ask unguarded
  use strict arg tag, calls
  self~askBeside(tag, calls)
::method askBeside private unguarded
  expose listener log
  use strict arg tag, calls
  reply
  a = self~askNow(calls)
  if log \== .nil then do i = 1 to calls~items
    how = "answered"; if \a[i]["OK"] then how = "no answer:" a[i]["CODE"]
    log~note("asked Cornerman" calls[i][1] || ":" how)
  end
  if listener \== .nil then listener~serviceCame(tag, a)
::method askNow unguarded
  expose state why
  use strict arg calls
  signal on syntax name broken
  lines = .array~new
  do i = 1 to calls~items; lines~append(self~request(i, calls[i][1], calls[i][2])); end
  r = self~said("bridge", lines)
  out = .array~new
  do i = 1 to calls~items; out~append(self~answer(r[1], i)); end
  do a over out
    if a["CODE"] == "NOT_SIGNED_IN" | a["CODE"] == "SIGNIN_ENDED" then do; state = "OUT"; why = a["WORDS"]; end
  end
  return out
broken:
  .DeskFault~announce("DeskService~askNow", rc, sigl, condition("O"), condition("D"))
  t = "The answer could not be read:" condition("O")~message
  out = .array~new
  do i = 1 to calls~items; out~append(self~failure("UNREADABLE", t)); end
  return out
/* ---- the allowance ---- Cornerman's own figures (usage.status, core dev37): nothing is calculated here but the bar */
::attribute usage get                  -- a directory: counted allowanceWlu usedWlu leftWlu extraWlu startsAgain, or .nil
::attribute usageState get             -- UNREAD  READ  UNCOUNTED  NOTOOL  FAILED
::method readUsage unguarded           -- the listener hears of it by usageCame
  expose usage usageState asking listener
  if self~begun then return
  reply
  signal on syntax name broken
  a = self~askNow(.array~of(.array~of("usage.status", .directory~new)))[1]
  if a["OK"] then self~takeUsage(a["DATA"])
  else do; usageState = "FAILED"; if a["CODE"] == "NO_RULES" then usageState = "NOTOOL"; usage = .nil; end
  asking = .false
  if listener \== .nil then listener~usageCame
  return
broken:
  .DeskFault~announce("DeskService~readUsage", rc, sigl, condition("O"), condition("D"))
  asking = .false; usageState = "FAILED"; usage = .nil
::method begun private                 -- one at a time
  expose asking
  if asking == .true then return .true
  asking = .true
  return .false
::method takeUsage unguarded
  expose usage usageState
  use strict arg d
  usage = .nil
  if d["counted"]~string == "no" then do; usageState = "UNCOUNTED"; return; end
  do k over .array~of("allowanceWlu", "usedWlu", "leftWlu")
    v = d[k]; if v == .nil then v = ""
    if \datatype(v~string, "N") then do; usageState = "FAILED"; return; end
  end
  usage = d; usageState = "READ"
::method usageWords unguarded          -- .array(words, ink)
  expose usage usageState
  select case usageState
    when "READ" then do
      t = usage["leftWlu"]~string "of" usage["allowanceWlu"]~string "WLU left this month."
      if usage["leftWlu"]~string > 0 then return .array~of(t, "ink")
      t = "Nothing is left of your" usage["allowanceWlu"]~string "WLU this month."
      x = usage["extraWlu"]; if x \== .nil then if datatype(x~string, "N") then if x~string > 0 then t = t "You allow" x~string "more beyond it."
      return .array~of(t, "amber")
    end
    when "UNCOUNTED" then return .array~of("Usage is not counted on this Cornerman.", "soft")
    when "NOTOOL" then return .array~of("Your Cornerman shows it on its own page.", "soft")
    when "FAILED" then return .array~of("It could not be read now.", "soft")
    otherwise return .array~of("", "soft")
  end
::method usageAgain unguarded          -- "It starts again on 1 January."
  expose usage usageState
  if usageState \== "READ" then return ""
  d = usage["startsAgain"]; if d == .nil then return ""
  parse value d~string with y "-" m "-" n .
  if \datatype(m, "W") | \datatype(n, "W") then return ""
  if m < 1 | m > 12 then return ""
  return "It starts again on" n~strip("L", "0") word("January February March April May June July August September October November December", m) || "."
::method request private unguarded
  use strict arg id, tool, args
  m = .directory~new
  m["io.modelcontextprotocol/protocolVersion"] = .JsonString~new("2026-07-28")
  who = .directory~new; who["name"] = "cornerman-desktop"; who["version"] = .JsonString~new(self~module_version)
  m["io.modelcontextprotocol/clientInfo"] = who
  m["io.modelcontextprotocol/clientCapabilities"] = .directory~new
  p = .directory~new; p["name"] = tool; p["arguments"] = args; p["_meta"] = m
  r = .directory~new; r["jsonrpc"] = .JsonString~new("2.0"); r["id"] = id; r["method"] = "tools/call"; r["params"] = p
  return .JSON~new~toJSON(r)~changeStr("0d"x, "")~changeStr("0a"x, "")
::method answer private unguarded
  use strict arg lines, id
  do l over lines
    d = self~object(l)
    if d == .nil then iterate
    if d["id"] \= id then iterate
    if d["error"] \== .nil then do
      e = d["error"]; c = ""
      if e["data"] \== .nil then if e["data"]~isA(.directory) then if e["data"]["code"] \== .nil then c = e["data"]["code"]~string
      if c == "" then return self~failure("REFUSED", "Cornerman refused the call:" e["message"])
      return self~failure(c, e["message"]~string)
    end
    s = d["result"]["structuredContent"]
    if s == .nil then leave
    bad = d["result"]["isError"]
    if bad \== .nil then if bad~value then return self~refusal(s)
    a = .directory~new; a["OK"] = .true; a["DATA"] = s; a["CODE"] = ""; a["WORDS"] = ""
    return a
  end
  return self~failure("UNREADABLE", "There was no answer that could be read.")
::method refusal private unguarded     -- Cornerman's own refusal, in words for a person
  use strict arg s
  c = ""; if s["code"] \== .nil then c = s["code"]~string
  t = ""; if s["detail"] \== .nil then t = s["detail"]~string~strip
  if t~startsWith("no such tool") | wordPos(c, "NOT_ENTITLED NOT_ENABLED") > 0 then return self~failure("NO_RULES", "Your Cornerman does not have the business rules for this account." t)
  select case c
    when "PLUGIN_UNAVAILABLE" then do; r = self~failure("NO_RULES", "The business rules of your Cornerman are not available now." t); r["AWAY"] = .true; return r; end      -- the plugin is there, and does not answer now
    when "ALLOWANCE_USED" then return self~failure(c, "Your allowance is used up for this month. Cornerman did nothing and charged nothing. On its Usage page you can allow more.")
    when "RATE_LIMITED" then return self~failure(c, "Too many calls. Wait a minute." t)
    when "REFUSED_SCOPE" then return self~failure(c, "Your account may not do this." t)
    when "SUSPENDED" then return self~failure(c, "This account is suspended." t)
    otherwise return self~failure(c, t~left(1)~upper || t~substr(2) || ".")
  end
::method failure private unguarded
  use strict arg code, words
  a = .directory~new; a["OK"] = .false; a["DATA"] = .nil; a["CODE"] = code; a["WORDS"] = words~strip
  return a
/* ---- small things ---- */
::method said private unguarded        -- runs the program; answers its lines and its error lines
  expose program
  use strict arg what, give
  out = .array~new; err = .array~new
  address system .DeskStart~line(self~quoted(program) what) with input using (give) output using (out) error using (err)
  if out~items = 0 then out~append("")
  return .array~of(out, err)
::method object private unguarded      -- a line as a directory, or .nil
  use strict arg l
  signal on syntax name no
  if l~strip~left(1) \== "{" then return .nil
  d = .JSON~new~fromJSON(l)
  if d~isA(.directory) then return d
no:
  .DeskFault~announce("DeskService~object", rc, sigl, condition("O"), condition("D"))
  return .nil
::method fileLines private unguarded
  use strict arg f
  signal on any name none
  if \SysIsFile(f) then return .array~new
  s = .stream~new(f); s~open("read shared")
  a = s~arrayIn; s~close
  return a
none:
  .DeskFault~announce("DeskService~fileLines", rc, sigl, condition("O"), condition("D"))
  return .array~new
::method quoted private unguarded
  use strict arg t
  if .RexxInfo~platform~caselessPos("WINDOWS") > 0 then return '"' || t || '"'
  return "'" || t~changeStr("'", "'\''") || "'"
::method tell private unguarded
  expose listener log state
  use strict arg what
  if log \== .nil & what == "SIGNIN" then do; how = "no"; if state == "IN" then how = "yes"; log~note("signed in:" how); end
  if listener \== .nil then listener~serviceChanged(what)
::requires "DeskStart.cls"
