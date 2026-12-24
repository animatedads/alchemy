/* RulesJudge.cls -- which rules apply, what each says, and what they decide
 *  together. The decision and the checks both use this and nothing else, so a
 *  fault that a check reports is one that a request would meet.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesCells.cls"

::class RulesJudge public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-23"
::attribute endpoint get
::attribute rowsUsed get
/* work is counted in rules heard. A limit lets a check stop in time and say
   so; the same rules always stop at the same place. 0 is no limit */
::attribute spent
::attribute limit
::method tired
  expose spent limit
  return limit > 0 & spent > limit
::method init
  expose endpoint deep keys results scopes rowsUsed facts asOf objects spent limit heard ears lists
  use strict arg endpoint
  spent = 0; limit = 0; heard = 0; ears = .directory~new; lists = .directory~new
  deep = .directory~new; keys = .directory~new; results = .directory~new; scopes = .directory~new; rowsUsed = .directory~new
  do u over endpoint~rules
    list = .array~new; self~gather(u, list); deep[u~id] = list
    f = .array~new
    do x over list
      do n over x~reads; if \endpoint~derived~hasIndex(n) & \f~hasItem(n) then f~append(n); end
      do n over x~scope~allIndexes~sort; if \f~hasItem(n) then f~append(n); do o over x~scope[n]~others; if \f~hasItem(o) then f~append(o); end; end
    end
    keys[u~id] = f~sort
  end

/* the rule and every rule it needs */
::method gather private
  expose endpoint
  use strict arg u, list
  if list~hasItem(u) then return
  list~append(u)
  do n over u~reads; if endpoint~derived~hasIndex(n) then do; h = endpoint~byId[endpoint~derived[n][1]]; if h \== .nil then self~gather(h, list); end; end

::method needs
  expose deep
  use strict arg u
  return deep[u~id]
/* facts of a request that the rule depends on, itself or through others */
::method fieldsOf
  expose keys
  use strict arg u
  return keys[u~id]

/* the request to judge; facts are already in normal form */
::method request
  expose facts asOf objects
  use strict arg facts, asOf
  objects = .directory~new; objects["FACTS"] = facts

/* SELECTED, OUT_OF_SCOPE, NOT_IN_FORCE or SCOPE_UNKNOWN, and why */
::method standing
  expose endpoint facts asOf objects
  use strict arg u
  if u~from \== "" then if asOf < u~from then return .array~of("NOT_IN_FORCE", "begins" .RulesField~pretty("DATE", u~from))
  if u~until \== "" then if asOf > u~until then return .array~of("NOT_IN_FORCE", "ended" .RulesField~pretty("DATE", u~until))
  unknown = ""
  do f over u~scope~allIndexes~sort
    v = .nil; if facts~hasIndex(f) then v = facts[f]
    m = u~scope[f]~matches(v, objects)
    if m == 0 then return .array~of("OUT_OF_SCOPE", "needs" f || ":" u~scope[f]~text || ", and it is" .RulesField~pretty(endpoint~fields[f]~type, v))
    if m == "?" then unknown = unknown f
  end
  if unknown \== "" then return .array~of("SCOPE_UNKNOWN", "not known:" unknown~strip)
  return .array~of("SELECTED", "")

/* what one rule says; kept for as long as its own facts are the same */
::method result
  expose endpoint facts asOf objects results keys rowsUsed
  use strict arg u
  key = u~id || "00"x || asOf
  do f over keys[u~id]
    if facts~hasIndex(f) then do; v = facts[f]; if v~isA(.Array) then v = v~identityHash; key = key || "00"x || v; end
    else key = key || "0001"x
  end
  if results~hasIndex(key) then return results[key]
  r = self~work(u)
  if u~language == "DECISION-TABLE" then do
    if \rowsUsed~hasIndex(u~id) then rowsUsed[u~id] = .directory~new
    if r~status \== "UNKNOWN" & r~status \== "BLOCKED" then do t over r~trace; rowsUsed[u~id][t] = .true; end
  end
  if results~items > 60000 then results = .directory~new
  results[key] = r
  return r

::method work private
  expose endpoint objects words
  use strict arg u
  mine = objects~copy
  do n over u~reads
    if \endpoint~derived~hasIndex(n) then iterate
    h = endpoint~byId[endpoint~derived[n][1]]
    if mine~hasIndex("RULE:" || h~id) then iterate
    s = self~standing(h)
    if s[1] == "SCOPE_UNKNOWN" then return .RuleResult~new(u~rule, "UNKNOWN", .nil, .array~of(n))
    if s[1] \== "SELECTED" then return .RuleResult~new(u~rule, "BLOCKED", .nil, .array~of("needs" n "from rule" h~id || ", which is" s[1]~changeStr("_", " ")~lower))
    r = self~result(h)
    if r~status == "UNKNOWN" then return .RuleResult~new(u~rule, "UNKNOWN", .nil, .array~of(n))
    if r~status \== "OK" then return .RuleResult~new(u~rule, "BLOCKED", .nil, .array~of("needs" n "from rule" h~id || ", which failed:" r~status r~trace~makeString("L", " ")))
    mine["RULE:" || h~id] = r
    if .RulesReading~of(r, endpoint~derived[n][2]) == .nil then return .RuleResult~new(u~rule, "BLOCKED", .nil, .array~of("needs" n || ", and rule" h~id "gives no value here"))
  end
  signal on syntax name failed
  return u~plugin~evaluate(u~rule, u~validation, mine, endpoint~words)
failed:
  return .RuleResult~new(u~rule, "ERROR", .nil, .array~of("the language failed:" condition("O")~message~string))

/* the rules that can speak to an output on the day of the request, each at its
   place in the endpoint; .nil for a rule that has nothing to say */
::method heardFor private
  expose endpoint asOf lists
  use strict arg o
  key = o || "00"x || asOf; if lists~hasIndex(key) then return lists[key]
  a = .array~new
  do u over endpoint~rules
    if u~gives~hasItem(o) & (u~from == "" | asOf >= u~from) & (u~until == "" | asOf <= u~until) then a~append(self~ear(u, o)); else a~append(.nil)
  end
  lists[key] = a; return a
/* the rule, its facts, the start of the key, and what it said for them. The day counts for
   a rule that reads others, and for one whose own days were not looked at yet */
::method ear private
  expose ears keys asOf
  use strict arg u, o
  key = u~id || "00"x || o || "00"x || asOf; if ears~hasIndex(key) then return ears[key]
  e = .array~of(u, keys[u~id], "", .directory~new, self~rowsOf(u)); ears[key] = e; return e
/* the tests of a table's rows: the field, the test, and what it said for each value, when that
   depends on the value alone. .nil for a rule that has regions, reads other rules or counts its rows */
::method rowsOf private
  expose deep rowsUsed
  use strict arg u
  if u~language \== "DECISION-TABLE" then return .nil
  v = u~validation; if u~scope~items > 0 | deep[u~id]~items > 1 then return .nil
  if v~status \== "VALID" | v~policy == "COLLECT COUNT" then return .nil
  if \rowsUsed~hasIndex(u~id) then rowsUsed[u~id] = .directory~new      /* it was heard, also when no row ever applies */
  rows = .array~new
  do row over v~rows
    a = .array~new
    do i = 1 to v~inputs~items
      t = row["TESTS"][i]; if t~text == "-" then iterate
      f = v~inputs[i]; memo = .nil; if t~others~items = 0 & \f~list & f~type \== "RELATION" then memo = .directory~new
      a~append(.array~of(f~name, t, memo))
    end
    rows~append(a)
  end
  return rows
/* V and the opinion; N nothing; U a fact is missing; or CONFLICT or FAILED and why */
::method hear private
  use strict arg u, o
  s = self~standing(u)[1]
  if s == "SCOPE_UNKNOWN" then return .array~of("U"); if s \== "SELECTED" then return .array~of("N")
  r = self~result(u); if r~status == "UNKNOWN" then return .array~of("U")
  if r~status == "ERROR" & u~language == "DECISION-TABLE" then if r~trace~items > 0 then if r~trace[1] == "TABLE_CONFLICT" then return .array~of("CONFLICT", "rows" r~trace~section(2)~makeString("L", ", ") "of table" u~id "apply together and its policy" u~validation~policy "does not allow that")
  if r~status \== "OK" then return .array~of("FAILED", "rule" u~id || ":" r~status || ":" r~trace~makeString("L", " "))
  v = u~says(r, o); if v == .nil then return .array~of("N")
  if v~isA(.Array) then return .array~of("FAILED", "rule" u~id || ":" v[2])
  return .array~of("V", .array~of(u, v))

/* One output: status VALUE, GAP, CONFLICT, FAILED or UNKNOWN; value; opinions
   (arrays of rule and value); winners; note */
::method output
  expose endpoint spent facts heard ears lists objects
  use strict arg o, only = (endpoint~rules)
  d = .directory~new; d["value"] = .nil; d["opinions"] = .array~new; d["winners"] = .array~new; d["note"] = ""; d["status"] = ""
  unknown = .false; spent = spent + 2; n = only~items
  if arg() < 2 then list = self~heardFor(o)
  else do; list = .array~new; do u over only; if u~gives~hasItem(o) then list~append(self~ear(u, o)); else list~append(.nil); end; end
  do i = 1 to n
    e = list[i]; if e == .nil then iterate
    /* most rules say nothing, and one failed test in each row is enough to know it. A test gives the
       same answer for the same value, and the same values come again and again */
    if e[5] \== .nil then do
      open = .false
      do row over e[5] until open
        no = .false
        do t over row until no
          v = facts[t[1]]; if v == .nil then iterate
          if t[3] == .nil then no = t[2]~matches(v, objects) == 0
          else do; no = t[3][v]; if no == .nil then do; no = t[2]~matches(v, objects) == 0; t[3][v] = no; end; end
        end
        open = \no
      end
      if \open then iterate
    end
    /* what a rule says depends on its own facts only: look there first */
    key = e[3]; do f over e[2]
      if facts~hasIndex(f) then do; v = facts[f]; if v~isA(.Array) then v = v~identityHash; key = key || "00"x || v; end
      else key = key || "0001"x
    end
    m = e[4][key]; if m == .nil then do; m = self~hear(e[1], o); e[4][key] = m; heard = heard + 1; end
    select case m[1]
      when "V" then d["opinions"]~append(m[2])
      when "N" then nop
      when "U" then unknown = .true
      otherwise do; spent = spent + i; d["status"] = m[1]; d["note"] = m[2]; d["winners"] = .array~of(e[1]~id); return d; end
    end
  end
  spent = spent + n; if heard > 60000 then do; heard = 0; ears = .directory~new; lists = .directory~new; end
  if unknown then do; d["status"] = "UNKNOWN"; return d; end
  how = endpoint~combine[o]; say_ = d["opinions"]
  if say_~items = 0 then do; d["status"] = "GAP"; return d; end
  if wordpos(how, "ANY UNIQUE LATEST SEVEREST PRIORITY") > 0 then do
    m = .array~new; do x over say_; if x[1]~mandatory then m~append(x); end
    if m~items > 0 then say_ = m
  end
  select
    when how == "PRIORITY" then do
      top = say_[1][1]~priority; do x over say_; if x[1]~priority > top then top = x[1]~priority; end
      a = .array~new; do x over say_; if x[1]~priority = top then a~append(x); end; say_ = a
    end
    when how == "LATEST" then do                      /* the rule that came into force last */
      top = ""; do x over say_; if x[1]~from > top then top = x[1]~from; end
      a = .array~new; do x over say_; if x[1]~from == top then a~append(x); end; say_ = a
    end
    when how == "SEVEREST" then do
      order = endpoint~output[o]~values; best = order~items + 1
      do x over say_; best = min(best, order~index(x[2]~string)); end
      a = .array~new; do x over say_; if order~index(x[2]~string) = best then a~append(x); end; say_ = a
    end
    when how == "UNIQUE" then if say_~items > 1 then do; self~take(d, say_); d["status"] = "CONFLICT"; d["note"] = "UNIQUE allows one opinion"; return d; end
    when how == "SUM" | how == "MIN" | how == "MAX" then do
      t = say_[1][2]
      do i = 2 to say_~items; v = say_[i][2]; if how == "SUM" then t = t + v; else if how == "MIN" then t = min(t, v); else t = max(t, v); end
      if how \== "SUM" then do; a = .array~new; do x over say_; if x[2] = t then a~append(x); end; say_ = a; end
      self~take(d, say_); d["value"] = t / 1
      if how == "SUM" then do; f = endpoint~output[o]~read(d["value"]); if f[1] \== "OK" then do; d["status"] = "FAILED"; d["note"] = "the sum:" f[2]; return d; end; end
      d["status"] = "VALUE"; return d
    end
    when how == "COLLECT" then do
      a = .array~new; do x over say_; if x[2]~isA(.RulesList) then a~appendAll(x[2]~items); else a~append(x[2]); end
      self~take(d, say_); d["value"] = .RulesList~new(a); d["status"] = "VALUE"; return d
    end
    otherwise nop
  end
  self~take(d, say_)
  do x over say_; if x[2]~string \== say_[1][2]~string then do; d["status"] = "CONFLICT"; d["note"] = "the rules do not agree"; return d; end; end
  d["status"] = "VALUE"; d["value"] = say_[1][2]
  return d

::method take private
  use strict arg d, list
  do x over list; d["winners"]~append(x[1]~id); end
