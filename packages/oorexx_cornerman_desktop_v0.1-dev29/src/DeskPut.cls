/* DeskPut.cls -- Cornerman desktop: a rule or a decision that the agent suggests in a conversation. The agent has no tool that
 * writes one. It is shown as a card; the person presses, and then it is written, in the person's name and with the agent named
 * beside it. What stands there already is shown first, and is not written over without a second press (DR08).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
::requires "DeskFault.cls"
::requires "DeskPage.cls"
::requires "DeskReader.cls"
::requires "DeskCases.cls"
::class DeskPut public subclass DeskReader
::constant module_version "0.1-dev29"
::constant module_lastChanged "2026-12-29"
::attribute app private
::attribute service private
::method init
  use strict arg app, service
  self~app = app; self~service = service
/* the text of a suggestion as a directory KIND GROUP ID DATA OLD ASKING, or a string that says why not */
::method parse class
  use strict arg text
  lines = text~changeStr("0d"x, "")~makeArray("0a"x)
  mark = lines[1]~strip; kind = mark~word(1)~substr(3)
  body = .array~new; do i = 2 to lines~items; l = lines[i]~strip; if l == "@@END" then leave; if l~left(3) \== "```" then body~append(lines[i]); end
  signal on syntax name no
  d = .JSON~new~fromJSON(body~makeString("L", " ")~strip)
  signal off syntax
  if \d~isA(.directory) then return "it is not one rule in JSON"
  o = .directory~new; o["KIND"] = kind; o["DATA"] = d; o["OLD"] = .nil; o["ASKING"] = .false; o["GROUP"] = ""
  key = "endpoint"; if kind == "RULE" then key = "id"; if kind == "POLICY" then key = "name"; if kind == "MATTER" then key = "matter"
  if d[key] == .nil then return "it has no `" || key || "`"
  o["ID"] = d[key]~string~strip
  if o["ID"] == "" | o["ID"]~words > 1 then return "its `" || key || "` is not one word"
  if kind == "RULE" then do
    o["GROUP"] = mark~subWord(2)~strip("B", "`")~strip
    if o["GROUP"]~words \= 1 then return "it does not name one group of rules"
    if d["rule"] == .nil & d["then"] == .nil & d["definition"] == .nil then return "it says no rule"
  end
  return o
no:
  .DeskFault~announce("DeskPut~parse", rc, sigl, condition("O"), condition("D"))
  return "it is not JSON that can be read"
::method dataOf private unguarded
  use strict arg e
  if e~data == .nil then e~data = self~class~parse(e~text)
  return e~data
::method title private unguarded
  use strict arg d
  if d["KIND"] == "RULE" then return self~first(d["DATA"], "title id") || ", in the group" d["GROUP"]
  return self~first(d["DATA"], "title endpoint matter")
::method body private unguarded        -- what it says, for the card
  use strict arg d, x
  if d["KIND"] == "RULE" then do
    t = self~first(x, "rule")~changeStr("0a"x, " "); if t == "" then t = self~short(x, "id title source")
    t = "`" || t || "`"; if self~first(x, "source") == "" then t = t || "0a"x || "It names no source."; else t = t || "0a"x || "Source:" self~first(x, "source") || "."
    rest = self~short(x, "id rule title source"); if self~first(x, "rule") \== "" & rest \== "" then t = t || "0a"x || rest || "."
    return t
  end
  l = .array~new
  if d["KIND"] == "MATTER" then do
    do y over self~rows(x, "facts"); w = "does not hold"; if self~yes(y, "holds") then w = "holds"; h = self~first(y, "have"); if h == "" then h = "nothing"; v = ""; if self~yes(y, "needsRecord") then v = " It holds only on a record."; l~append("Fact `" || self~first(y, "id") || "`:" self~first(y, "says") || ". It" w || ", we have:" h || "." || v); end
    do y over self~rows(x, "decisions"); h = ""; do z over self~list(y, "needs"); h = h || ", `" || z~string || "`"; end; l~append("Decision `" || self~first(y, "id") || "`:" self~first(y, "says") || ". It needs" h~substr(3) || "."); end
    l~append("What a decision needs cannot be changed afterwards.")
    return l~makeString("L", "0a"x)
  end
  if d["KIND"] == "POLICY" then do
    do b over .DeskCases~sentences(x); l~append(b~text); end
    e = ""; do y over self~list(x, "ends"); e = e || "," y~string~lower; end; l~append("A case ends as:" e~substr(3) || ".")
    return l~makeString("L", "0a"x)
  end
  do p over self~rows(x, "parameters"); w = self~first(p, "title"); if w \== "" then w = "(" || w || ")"; l~append("It asks for `" || self~first(p, "name") || "`:" strip(self~first(p, "type")~lower w) || "."); end
  do p over self~rows(x, "returns"); v = ""; if p["values"]~isA(.array) then v = "one of" self~short(p, "name type title"); l~append("It answers `" || self~first(p, "name") || "`" strip(v) || "."); end
  g = ""; do y over self~list(x, "groups"); n = y; if y~isA(.directory) then n = self~first(y, "group"); g = g || ", " || n; end; if g \== "" then l~append("Its rules stand in:" g~substr(3) || ".")
  r = self~short(x, "endpoint title parameters returns groups"); if r \== "" then l~append(r || ".")
  return l~makeString("L", "0a"x)
::method one private unguarded          -- a request with one field
  use strict arg k, v
  d = .directory~new; d[k] = .JsonString~new(v); return d
::method short private unguarded
  use strict arg x, without
  t = ""; do k over x~allIndexes~sort; if wordPos(k, without) = 0 then t = t || "; " || k self~shown(x[k]); end
  return t~substr(3)
::method block unguarded
  use strict arg e, n
  B = .DeskBlock; d = self~dataOf(e); fate = e~who~word(1)
  if d~isA(.string) then return B~new("CARD", "This looks like a rule, but it cannot be used:" d || ". Ask for it again.", "amber")
  acts = .array~new; t = self~body(d, d["DATA"]); tone = "steel"; state = "Not put in yet"; stateTone = "amber"
  what = "rule"; if d["KIND"] \== "RULE" then what = "decision"; if d["KIND"] == "POLICY" then what = "policy"; if d["KIND"] == "MATTER" then what = "matter"
  select
    when fate == "IN" then do
      tone = "green"; state = "In your Cornerman"; stateTone = "green"; if d["KIND"] == "POLICY" then t = t || "0a"x || "New cases follow it. A case that is open keeps the version it was opened under."; else if d["KIND"] == "MATTER" then t = t || "0a"x || "It stands under Decisions, Matters."; else t = t || "0a"x || "It counts after the next release."
      if e~who~word(2) == "BAD" then do; tone = "amber"; state = "In, but not right yet"; stateTone = "amber"; end
      acts~append(.array~of("Go to Decisions", "mode DECIDE", .false)); if e~said \== "" then acts~append(.array~of("Tell the agent", "puttell" n, .false))
    end
    when fate == "LEFT" then do; tone = ""; state = "Left"; stateTone = ""; end
    when d["ASKING"] then t = t || "0a"x || "Asking your Cornerman..."
    when self~service~state \== "IN" then t = t || "0a"x || "Sign in under Decisions first."
    otherwise do
      label = "Put it in"
      if d["OLD"] \== .nil then do; t = t || "0a"x || "There is a" what "of this name already. This takes its place:" || "0a"x || self~body(d, d["OLD"]); label = "Yes, put it in its place"; tone = "amber"; end
      acts~append(.array~of(label, "put" n, .true)); acts~append(.array~of("Leave it", "putleave" n, .false))
      if e~said \== "" then acts~append(.array~of("Tell the agent", "puttell" n, .false))
    end
  end
  if e~said \== "" then do; t = t || "0a"x || e~said; if fate == "WAITING" then tone = "amber"; end
  k = B~new("CARD", t, tone, acts, self~title(d)); k~state = state; k~stateTone = stateTone
  return k
/* ---- what the person does ---- */
::method act unguarded
  use strict arg verb, n, c
  e = c~entries[n]; if e == .nil then return
  if e~kind \== "RULE" then return
  d = self~dataOf(e); if d~isA(.string) | (e~who \== "WAITING" & \(verb == "puttell" & e~who == "IN BAD")) then return
  if verb == "putleave" then do; e~who = "LEFT"; e~said = ""; self~app~keep(c); return; end
  if verb == "puttell" then do; t = e~said; e~said = ""; self~app~sendTask("Your suggestion" self~title(d) "is not right yet. My Cornerman says:" t "Look at it again and suggest it once more, whole."); return; end
  if d["ASKING"] then return
  d["ASKING"] = .true; e~said = ""
  if d["KIND"] == "MATTER" then do; self~service~ask("put WRITE" c~id n, .array~of(.array~of("sheet.keep", self~args("request", self~text(d["DATA"]))))); return; end      -- a sheet that is there is never written over: the plugin refuses
  if d["KIND"] == "POLICY" then call = .array~of("cases.policies", self~args("request", self~text(self~one("policy", d["ID"]~upper))))
  else if d["KIND"] == "RULE" then call = .array~of("rules.groups", self~args("group", d["GROUP"])); else call = .array~of("rules.endpoint_get", self~args("endpoint", d["ID"]))
  self~service~ask("put LOOK" c~id n, .array~of(call))
::method came unguarded                -- an answer; the conversation is the one that was asked from
  use strict arg what, n, c, answers
  e = c~entries[n]; if e == .nil then return
  d = self~dataOf(e); if d~isA(.string) then return
  signal on syntax name odd
  if \self~took(what, n, c, e, d, answers[1]) then d["ASKING"] = .false      -- last of all: until then a press does nothing, and nobody sees half a result
  return
odd:
  .DeskFault~announce("DeskPut~came", rc, sigl, condition("O"), condition("D"))
  d["ASKING"] = .false; e~said = "The answer could not be read. Look under Decisions to see whether it is there."
::method took private unguarded        -- .true: one more call is under way
  use strict arg what, n, c, e, d, a
  if what == "LOOK" then do
    old = .nil
    if a["OK"] then do
      if d["KIND"] == "POLICY" then do; if a["DATA"]["text"]~isA(.directory) then old = a["DATA"]["text"]; end
      else if d["KIND"] == "RULE" then do r over self~rows(a["DATA"], "rules"); if self~first(r["rule"], "id") == d["ID"] then old = r["rule"]; end
      else old = a["DATA"]["definition"]
    end
    else if a["CODE"] \== "NOT_FOUND" then do; e~said = a["WORDS"]; return .false; end
    if old \== .nil then do
      if d["OLD"] == .nil then do; d["OLD"] = old; return .false; end                                  -- shown first
      if self~text(d["OLD"]) \== self~text(old) then do; d["OLD"] = old; e~said = "It was changed meanwhile. Look at it again."; return .false; end
    end
    if d["KIND"] == "POLICY" then do
      r = self~one("by", "DESKTOP"); if self~app~decisions~cases~who \== "" then r = self~one("by", self~app~decisions~cases~who); r["policy"] = d["DATA"]
      call = .array~of("cases.policy_put", self~args("request", self~text(r)))
    end
    else if d["KIND"] == "RULE" then call = .array~of("rules.rule_put", self~args("group", d["GROUP"], "rule", self~text(d["DATA"]), "agent", c~agent))
    else call = .array~of("rules.endpoint_put", self~args("definition", self~text(d["DATA"]), "agent", c~agent))
    self~service~ask("put WRITE" c~id n, .array~of(call))
    return .true
  end
  if a["OK"] & d["KIND"] == "MATTER" then if self~first(a["DATA"], "status") \== "DONE" then do
    e~said = "It was not kept:" self~first(a["DATA"], "why") || "."; if self~first(a["DATA"], "status") == "POLICY_NEEDED" then e~said = "It was not kept: first somebody has to say under Decisions, Matters, for how long sheets are kept."
    self~app~keep(c); return .false
  end
  if a["OK"] & d["KIND"] == "POLICY" then if wordPos(self~first(a["DATA"], "status"), "PUBLISHED UNCHANGED") = 0 then do
    e~said = .DeskCases~problemsOf(a["DATA"]); d["OLD"] = .nil; self~app~keep(c); return .false
  end
  if a["OK"] then do; 
    e~who = "IN"; d["OLD"] = .nil; e~said = ""
    do f over self~rows(a["DATA"], "findings"); w = self~first(f, "message"); if w \== "" & self~first(f, "severity") \== "NOTE" then e~said = strip(e~said "Cornerman says:" w || "."); if self~first(f, "severity") == "ERROR" then e~who = "IN BAD"; end
  end
  else do; e~said = a["WORDS"]; if a["CODE"] == "UNCERTAIN" then e~said = a["WORDS"] "Look under Decisions to see whether it is there."; end
  self~app~keep(c)
  return .false
