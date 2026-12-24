/* RulesBook.cls -- groups of rules with branches, dates and a history that
 *  cannot be changed unseen. Nothing is ever overwritten but the pointers of a
 *  group: a change writes a new revision of a rule and a new entry.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesSay.cls"
::requires "RulesPlain.cls"
::requires "crypto.cls"

::class RulesBook public
::constant module_version "0.1-dev11"
::constant module_lastChanged "2026-12-23"
::constant known "id title rule when then language version definition output regions exceptRegions from until applies priority mandatory map source owner"
/* store: put, get, entries. now: RFC 3339 time. by: who is at work */
::method init
  expose store now by
  use strict arg store, now, by

::attribute now get
::method storeOf
  expose store
  return store

::method digest class
  use strict arg text
  return .SHA256~new(text)~digest~lower
::method failed class
  use strict arg code, detail
  d = .directory~new; d["error"] = code; d["detail"] = detail
  return d
::method isError class
  use strict arg d
  if \d~isA(.Directory) then return .false
  return d~hasIndex("error")
::method goodName class
  use strict arg n
  if n == "" | n~length > 60 then return .false
  return n~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-") = 0

::method load
  expose store
  use strict arg key
  t = store~get(key); if t == .nil then return .nil
  return .RulesSay~read(t)
::method save
  expose store
  use strict arg key, d
  return store~put(key, .RulesSay~json(d))

::method group
  use strict arg name
  return self~load("G|" || name)
::method entry
  use strict arg group, n
  return self~load("K|" || group || "|" || n)
::method revision
  use strict arg group, id, n
  return self~load("R|" || group || "|" || id || "|" || n)

/* the head of a branch: the entry, or an error */
::method head
  use strict arg group, branch
  if \self~class~goodName(group) then return self~class~failed("INVALID_ARGUMENT", "a group name has 1 to 60 letters, digits, . _ or -")
  g = self~group(group); if g == .nil then return self~class~failed("NOT_FOUND", "no group" group)
  if branch == "" then branch = "main"
  if \g["branches"]~hasIndex(branch) then return self~class~failed("NOT_FOUND", "group" group "has no branch" branch "(it has" g["branches"]~allIndexes~sort~makeString("L", ", ") || ")")
  e = self~entry(group, g["branches"][branch]~string); if e == .nil then return self~class~failed("INTERNAL", "entry" g["branches"][branch]~string "of group" group "is missing")
  return e

/* one more entry on a branch. state: rule id to its revisions in force, the
   earliest first */
::method write private
  expose now by
  use strict arg group, g, branch, state, parents, action, reason, changes
  n = g["next"]~string; e = .directory~new
  e["entry"] = .RulesSay~num(n); e["group"] = group; e["branch"] = branch; e["state"] = state; e["action"] = action; e["reason"] = reason; e["by"] = by; e["at"] = now; e["changes"] = changes
  p = .array~new; do x over parents; q = .directory~new; q["entry"] = .RulesSay~num(x["entry"]~string); q["digest"] = x["digest"]; p~append(q); end; e["parents"] = p
  e["digest"] = self~class~digest(.RulesSay~json(e))
  if \self~save("K|" || group || "|" || n, e) then return self~class~failed("INTERNAL", "the entry could not be written")
  g["next"] = .RulesSay~num(n + 1); g["branches"][branch] = .RulesSay~num(n)
  if \self~save("G|" || group, g) then return self~class~failed("INTERNAL", "the entry is written, and the branch could not be moved to it: do it again")
  return e

/* put a rule, or a new revision of it. With a coming-into-force date later
   than the rule in force, the old one goes on until the day before. With the
   same or an earlier date it takes the place of the later ones. */
::method put
  expose now by
  use strict arg group, branch, rule, reason
  if \self~class~goodName(group) then return self~class~failed("INVALID_ARGUMENT", "a group name has 1 to 60 letters, digits, . _ or -")
  why = self~problem(rule); if why \== "" then return self~class~failed("INVALID_ARGUMENT", why)
  id = rule["id"]~string; g = self~group(group); parents = .array~new; state = .directory~new
  if branch == "" then branch = "main"
  if g == .nil then do
    if branch \== "main" then return self~class~failed("NOT_FOUND", "no group" group || ": the first rule goes on the branch main")
    g = .directory~new; g["next"] = .RulesSay~num(1); g["branches"] = .directory~new; g["revisions"] = .directory~new; g["by"] = by; g["at"] = now
  end
  else do; h = self~head(group, branch); if self~class~isError(h) then return h; parents~append(h); state = h["state"]~copy; end
  text = .RulesSay~json(rule); last = 0; if g["revisions"]~hasIndex(id) then last = g["revisions"][id]~string
  have = .array~new; if state~hasIndex(id) then have = state[id]
  do n over have; r = self~revision(group, id, n~string); if r \== .nil then if .RulesSay~json(r["rule"]) == text then return self~class~failed("CONFLICT", "nothing changed: this is revision" n~string "of" id); end
  r = .directory~new; r["rule"] = rule; r["revision"] = .RulesSay~num(last + 1); r["by"] = by; r["at"] = now; r["reason"] = reason; r["branch"] = branch
  /* what it was made from: the revision in force on this branch */
  if have~items > 0 then r["from"] = have~lastItem; else r["from"] = .nil
  begin = self~dateOf(rule, "from"); keep = .array~new
  do n over have; o = self~revision(group, id, n~string); if o \== .nil then if self~dateOf(o["rule"], "from") < begin then keep~append(n); end
  keep~append(r["revision"]); state[id] = keep
  if \self~save("R|" || group || "|" || id || "|" || (last + 1), r) then return self~class~failed("INTERNAL", "the rule could not be written")
  g["revisions"][id] = .RulesSay~num(last + 1)
  c = .directory~new; c["rule"] = id; c["revision"] = .RulesSay~num(last + 1); c["digest"] = self~class~digest(.RulesSay~json(r)); if have~items = 0 then c["what"] = "added"; else c["what"] = "changed"
  return self~write(group, g, branch, state, parents, c["what"] id, reason, .array~of(c))

::method dateOf
  use strict arg rule, name
  if rule[name] == .nil then return ""
  return .RulesField~date(rule[name]~string)

/* take a rule off a branch; its history stays */
::method take
  use strict arg group, branch, id, reason
  h = self~head(group, branch); if self~class~isError(h) then return h
  if \h["state"]~hasIndex(id) then return self~class~failed("NOT_FOUND", "no rule" id "on branch" h["branch"])
  state = h["state"]~copy; state~remove(id); if branch == "" then branch = "main"
  c = .directory~new; c["rule"] = id; c["what"] = "removed"
  return self~write(group, self~group(group), branch, state, .array~of(h), "removed" id, reason, .array~of(c))

::method branch
  use strict arg group, name, from, reason
  if \self~class~goodName(name) then return self~class~failed("INVALID_ARGUMENT", "a branch name has 1 to 60 letters, digits, . _ or -")
  h = self~head(group, from); if self~class~isError(h) then return h
  g = self~group(group); if g["branches"]~hasIndex(name) then return self~class~failed("CONFLICT", "group" group "has a branch" name "already")
  if from == "" then from = "main"
  return self~write(group, g, name, h["state"], .array~of(h), "branched from" from, reason, .array~new)

/* the shape of a rule: what can be said before an endpoint is known */
::method problem
  use strict arg rule
  if \rule~isA(.Directory) then return "a rule is a JSON object"
  do k over rule~allIndexes; if wordpos(k, self~known) = 0 then return "a rule has a property that is not known:" k "(known:" self~known || ")"; end
  if rule["id"] == .nil then return "a rule needs an id"
  if \self~class~goodName(rule["id"]~string) then return "a rule id has 1 to 60 letters, digits, . _ or -"
  do k over .array~of("from", "until"); if rule[k] \== .nil then if .RulesField~date(rule[k]~string) == "" then return k "is not a date YYYY-MM-DD:" rule[k]~string; end
  if rule["from"] \== .nil & rule["until"] \== .nil then if self~dateOf(rule, "from") > self~dateOf(rule, "until") then return "the rule ends before it begins"
  easy = rule["when"] \== .nil | rule["then"] \== .nil; full = rule["language"] \== .nil | rule["definition"] \== .nil
  if rule["rule"] \== .nil then do
    if easy | full then return "a rule is one of: rule (a sentence), when and then, language and definition"
    p = .RulesPlain~new(rule["rule"]~string); if p~problem \== "" then return "the rule cannot be read at character" p~start || ":" p~problem
  end
  else do
  if easy & full then return "a rule has when and then, or language and definition, not both"
  if \easy & \full then return "a rule needs rule (a sentence), or when and then, or language and definition"
  if easy then do; if \rule["then"]~isA(.Directory) then return "then is an object: what comes back, and its value"; if rule["then"]~items = 0 then return "then is empty"; if rule["when"] \== .nil then if \rule["when"]~isA(.Directory) then return "when is an object: parameter to test"; end
  else if rule["language"] == .nil | rule["definition"] == .nil then return "a rule needs both language and definition"
  end
  do k over .array~of("regions", "exceptRegions"); if rule[k] \== .nil then if \rule[k]~isA(.Array) then return k "is a list"; end
  return ""

/* the rules of a state with the days each revision is in force: arrays of id,
   revision number, record, first day, last day ("" for open) */
::method timeline
  use strict arg group, state
  out = .array~new
  do id over state~allIndexes~sort
    list = state[id]
    do i = 1 to list~items
      r = self~revision(group, id, list[i]~string); if r == .nil then return self~class~failed("INTERNAL", "revision" list[i]~string "of rule" id "is missing")
      first = self~dateOf(r["rule"], "from"); last = self~dateOf(r["rule"], "until")
      if i < list~items then do
        q = self~revision(group, id, list[i + 1]~string); if q == .nil then return self~class~failed("INTERNAL", "revision" list[i + 1]~string "of rule" id "is missing")
        stop = date("S", date("B", self~dateOf(q["rule"], "from"), "S") - 1, "B"); if last == "" then last = stop; else last = min(last, stop)
      end
      out~append(.array~of(id, list[i]~string, r, first, last))
    end
  end
  return out

/* what differs between two states: arrays of rule, what, revisions left and right */
::method differences
  use strict arg a, b_
  ids = .directory~new; do k over a~allIndexes; ids[k] = 1; end; do k over b_~allIndexes; ids[k] = 1; end
  out = .array~new
  do id over ids~allIndexes~sort
    l = self~key(a, id); r = self~key(b_, id)
    if l == r then iterate
    what = "changed"; if l == "" then what = "added"; if r == "" then what = "removed"
    out~append(.array~of(id, what, l, r))
  end
  return out
::method key private
  use strict arg state, id
  if \state~hasIndex(id) then return ""
  a = .array~new; do n over state[id]; a~append(n~string); end
  return a~makeString("L", ",")

::method compare
  use strict arg group, from, into
  a = self~head(group, into); if self~class~isError(a) then return a
  c = self~head(group, from); if self~class~isError(c) then return c
  d = .directory~new; d["group"] = group; d["from"] = c["branch"]; d["into"] = a["branch"]; d["changes"] = .array~new
  do x over self~differences(a["state"], c["state"])
    e = .directory~new; e["rule"] = x[1]; e["what"] = x[2]; e["into"] = self~texts(group, x[1], x[3]); e["from"] = self~texts(group, x[1], x[4]); d["changes"]~append(e)
  end
  return d
::method texts private
  use strict arg group, id, list
  a = .array~new
  if list \== "" then do n over list~makeArray(","); r = self~revision(group, id, n); if r \== .nil then do; e = .directory~new; e["revision"] = .RulesSay~num(n); e["rule"] = r["rule"]; a~append(e); end; end
  return a

/* every entry that led to this one */
::method behind private
  use strict arg group, e
  seen = .directory~new; todo = .array~of(e)
  do while todo~items > 0
    x = todo~remove(todo~last); n = x["entry"]~string; if seen~hasIndex(n) then iterate
    seen[n] = x
    do p over x["parents"]; if \seen~hasIndex(p["entry"]~string) then do; y = self~entry(group, p["entry"]~string); if y \== .nil then todo~append(y); end; end
  end
  return seen

/* bring what changed on one branch into another. keep: rule id to "from" or
   "into", for rules that both sides changed */
::method merge
  use strict arg group, from, into, keep, reason
  a = self~head(group, into); if self~class~isError(a) then return a
  c = self~head(group, from); if self~class~isError(c) then return c
  if into == "" then into = "main"
  if from == "" then from = "main"
  if from == into then return self~class~failed("INVALID_ARGUMENT", "from and into are the same branch")
  one = self~behind(group, a); two = self~behind(group, c); base = 0
  do n over one~allIndexes; if two~hasIndex(n) & n > base then base = n; end
  if base = 0 then old = .directory~new; else old = one[base]["state"]
  state = a["state"]~copy; both = .array~new; changes = .array~new
  do x over self~differences(old, c["state"])
    id = x[1]; mine = self~key(a["state"], id); was = self~key(old, id); theirs = self~key(c["state"], id)
    if mine == theirs then iterate
    if mine \== was then do
      choice = ""; if keep[id] \== .nil then choice = keep[id]~string
      if choice \== "from" & choice \== "into" then do; e = .directory~new; e["rule"] = id; e["into"] = self~texts(group, id, mine); e["from"] = self~texts(group, id, theirs); both~append(e); iterate; end
      if choice == "into" then iterate
    end
    if theirs == "" then state~remove(id); else state[id] = c["state"][id]
    e = .directory~new; e["rule"] = id; e["what"] = x[2]; changes~append(e)
  end
  d = .directory~new; d["group"] = group; d["from"] = from; d["into"] = into
  if both~items > 0 then do; d["status"] = "BOTH_CHANGED"; d["both"] = both; d["why"] = "nothing is merged: say for each of these rules which side to keep"; return d; end
  if changes~items = 0 then do; d["status"] = "NOTHING_TO_MERGE"; return d; end
  e = self~write(group, self~group(group), into, state, .array~of(a, c), "merged" from, reason, changes); if self~class~isError(e) then return e
  d["status"] = "MERGED"; d["entry"] = e["entry"]; d["changes"] = changes
  return d

/* the history of one rule, or of the group when id is "" */
::method history
  use strict arg group, id
  g = self~group(group); if g == .nil then return self~class~failed("NOT_FOUND", "no group" group)
  d = .directory~new; d["group"] = group; d["chain"] = self~verify(group); a = .array~new
  if id == "" then do n = 1 to g["next"]~string - 1
    e = self~entry(group, n); if e == .nil then iterate
    x = .directory~new; do k over .array~of("entry", "branch", "action", "reason", "by", "at", "digest"); x[k] = e[k]; end; a~append(x)
  end
  else do
    if \g["revisions"]~hasIndex(id) then return self~class~failed("NOT_FOUND", "group" group "never had a rule" id)
    d["rule"] = id
    do n = 1 to g["revisions"][id]~string
      r = self~revision(group, id, n); if r == .nil then iterate
      x = .directory~new; do k over .array~of("revision", "by", "at", "reason", "branch", "rule"); x[k] = r[k]; end
      x["changed"] = .array~new; if r["from"] \== .nil then do; o = self~revision(group, id, r["from"]~string); if o \== .nil then x["changed"] = self~changed(o["rule"], r["rule"]); x["madeFrom"] = r["from"]; end
      x["inForce"] = .array~new
      do bn over g["branches"]~allIndexes~sort
        h = self~entry(group, g["branches"][bn]~string); if h == .nil then iterate
        t = self~timeline(group, h["state"]); if self~class~isError(t) then iterate
        do y over t; if y[1] == id & y[2] = n then do; z = .directory~new; z["branch"] = bn; z["from"] = self~day(y[4]); z["until"] = self~day(y[5]); x["inForce"]~append(z); end; end
      end
      a~append(x)
    end
  end
  d["history"] = a
  return d
::method day private
  use strict arg s
  if s == "" then return ""
  return .RulesField~pretty("DATE", s)
::method changed private
  use strict arg a, b_
  ids = .directory~new; do k over a~allIndexes; ids[k] = 1; end; do k over b_~allIndexes; ids[k] = 1; end; out = .array~new
  do k over ids~allIndexes~sort
    l = "none"; if a[k] \== .nil then l = .RulesSay~json(a[k]); r = "none"; if b_[k] \== .nil then r = .RulesSay~json(b_[k])
    if l \== r then do; e = .directory~new; e["what"] = k; e["was"] = l; e["is"] = r; out~append(e); end
  end
  return out

/* INTACT, or BROKEN and where: every entry and every revision against the
   digests that later entries hold */
::method verify
  use strict arg group
  d = .directory~new; d["state"] = "INTACT"; d["where"] = ""; g = self~group(group)
  do n = 1 to g["next"]~string - 1
    e = self~entry(group, n); if e == .nil then do; d["state"] = "BROKEN"; d["where"] = "entry" n "is missing"; return d; end
    c = e~copy; c~remove("digest")
    if self~class~digest(.RulesSay~json(c)) \== e["digest"] then do; d["state"] = "BROKEN"; d["where"] = "entry" n "was altered"; return d; end
    do p over e["parents"]; q = self~entry(group, p["entry"]~string); if q == .nil then do; d["state"] = "BROKEN"; d["where"] = "entry" p["entry"]~string "is missing"; return d; end
      if q["digest"] \== p["digest"] then do; d["state"] = "BROKEN"; d["where"] = "entry" p["entry"]~string "is not the one that entry" n "followed"; return d; end; end
    do c over e["changes"]; if c["digest"] == .nil then iterate
      r = self~revision(group, c["rule"], c["revision"]~string); if r == .nil then do; d["state"] = "BROKEN"; d["where"] = "rule" c["rule"] "revision" c["revision"]~string "is missing"; return d; end
      if self~class~digest(.RulesSay~json(r)) \== c["digest"] then do; d["state"] = "BROKEN"; d["where"] = "rule" c["rule"] "revision" c["revision"]~string "was altered"; return d; end; end
  end
  return d
