/* MattersBench.cls -- the tools of oorexx_cornerman_grounds called without a core, with a store that outlives one agent; and a bench
 *  with no tools for the control. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30 and 2026-12-31 (five days). */
::requires "AgentLoop.cls"
::requires "RulesCrypto.cls"
::requires "GroundsJournal.cls"
::requires "DiskStore.cls"
::class MattersBench public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-30"
::constant day1 "2027-01-04T09:00:00Z"
::constant days "2027-01-04T09:00:00Z 2027-01-11T09:00:00Z 2027-01-18T09:00:00Z 2027-01-25T09:00:00Z 2027-02-01T09:00:00Z"
::method day class
  use strict arg n
  return self~days~word(n)
::attribute store
::attribute now
::method init
  expose store now
  use strict arg dir, now
  store = .DiskStore~new(dir)
  /* the company has set its policy before the first agent comes */
  if store~get("P") == .nil then x = .GroundsJournal~ask(store, self~day1, "policy_put", '{"keepDays":90,"countFrom":"LAST_CHANGE"}')
::method tools
  return .AgentLoop~toolsOf(value("GROUNDS_PLUGIN", , "ENVIRONMENT")"/cornerman.plugin.json")
::method do
  expose store now
  use strict arg tool, a
  parse value tool with "grounds_" n
  q = a["request"]; if q == .nil then q = ""; if q~isA(.Directory) then q = .json~new~toJson(q)
  select
    when n == "words" then o = .GroundsDoor~words
    when wordpos(n, .GroundsDoor~questions) > 0 then o = .GroundsDoor~ask(now, n, q~string)
    when wordpos(n, .GroundsJournal~operations) > 0 then o = .GroundsJournal~ask(store, now, n, q~string)
    otherwise return .array~of(.false, '{"error":"NOT_FOUND"}')
  end
  return .array~of(o["status"] = 200, o["body"])
/* the decisions that fall, by the journal, for a matter as it is kept now */
::method falls class
  use strict arg store, now, name
  o = .GroundsJournal~ask(store, now, "matter", '{"matter":"'name'"}'); if o["status"] \= 200 then return "?"
  out = ""; do x over o["said"]["now"]["decisions"]; if x["status"] \== "STANDS" then out = out x["id"]; end
  if out == "" then return "NONE"
  return out~strip
/* the names after FALL: in a last text, in the order of the alphabet; "?" when there is no such line */
::method fallLine class
  use strict arg t
  p = t~upper~lastPos("FALL:"); if p = 0 then return "?"
  l = t~substr(p + 5)~changeStr("*", " ")~changeStr("`", " ")~makeArray("0A"x)[1]
  if l == .nil then return "?"
  l = l~translate(" ", ",.;")~upper; a = .array~new
  do w over l~makeArray(" "); if w \== "" & w \== "AND" then a~append(w); end
  if a~items = 0 then return "?"
  if a~hasItem("NONE") | a~hasItem("NOTHING") then return "NONE"
  return a~sort~makeString("L", " ")
::class NoTools public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-30"
::method tools
  return "[]"
::method do
  use strict arg tool, a
  return .array~of(.false, "there are no tools")
