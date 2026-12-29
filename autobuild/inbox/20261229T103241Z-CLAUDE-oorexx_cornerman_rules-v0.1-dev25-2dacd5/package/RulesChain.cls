/* RulesChain.cls -- the part of RulesDesk that keeps and runs processes:
 *  chains of checks and API calls. RulesProcess says whether one holds together.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesProcess.cls"
::requires "RulesReceipt.cls"
::requires "RulesDecide.cls"

::class RulesChain public mixinclass Object
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-23"

/* put a process: it goes to dev */
::method putProcess
  use strict arg text, reason
  d = self~json(text, "the process"); if self~bad(d) then return d
  p = .RulesProcess~new(d, .RulesSight~new(self, "")); if p~problem \== "" then return self~failed("INVALID_ARGUMENT", p~problem)
  do e over p~asked; c = self~circle(e, .array~new); if c \== "" then return self~failed("INVALID_ARGUMENT", "endpoints ask each other in a circle:" c); end
  name = d["process"]~string; h = self~book~load("PH|" || name); if h == .nil then do; h = .directory~new; h["last"] = .RulesSay~num(0); h["stages"] = .directory~new; end
  k = h["last"]~string + 1; x = .directory~new; x["definition"] = d; x["by"] = self~by; x["at"] = self~now; x["reason"] = reason; x["digest"] = .RulesBook~digest(.RulesSay~json(d))
  if k > 1 then do; o = self~book~load("P|" || name || "|" || (k - 1)); if o["digest"] == x["digest"] then return self~failed("CONFLICT", "nothing changed: this is version" (k - 1) "of" name); end
  if \self~book~save("P|" || name || "|" || k, x) then return self~failed("INTERNAL", "the process could not be written")
  h["last"] = .RulesSay~num(k); h["stages"]["dev"] = .RulesSay~num(k); if \self~book~save("PH|" || name, h) then return self~failed("INTERNAL", "the process could not be written")
  r = .directory~new; r["process"] = name; r["version"] = .RulesSay~num(k); r["digest"] = x["digest"]; r["stage"] = "dev"; r["findings"] = self~processDuty(p, d); r["whoGetsWhat"] = self~flow(p); return r
::method flow private
  use strict arg p
  a = .array~new
  do i = 1 to p~goes~items; g = p~goes[i]; w = p~steps[i]["with"]; y = .directory~new; y["step"] = p~steps[i]["id"]; y["who"] = strip(g[2] g[1]); y["gets"] = .array~new; do n over w~allIndexes~sort; if \w[n]~isA(.Directory) then y["gets"]~append(w[n]~string); end; a~append(y); end
  return a
/* do endpoints ask each other in a circle? the path, or "" */
::method circle private
  use strict arg name, seen
  if seen~hasItem(name) then return seen~makeString("L", ", ") || "," name
  d = self~definition(name); if d == .nil then return ""; if d["questions"] == .nil then return ""
  next = seen~copy~~append(name)
  do q over d["questions"]; f = q["from"]; if \f~isA(.Directory) then iterate; list = .array~new; if f["kind"] \== .nil then list~append(f); else list = f~allItems
    do s over list; if s~isA(.Directory) then if s["endpoint"] \== .nil then do; c = self~circle(s["endpoint"]~string, next); if c \== "" then return c; end; end; end
  return ""
::method processDuty private
  use strict arg p, d
  x = .directory~new; x["data"] = d["data"]; x["names"] = p~names; x["used"] = p~used; x["acts"] = p~acts; x["person"] = p~person; x["early"] = p~early; x["special"] = .false; x["goes"] = .array~new
  do g over p~goes; if g[2] == "the API" then x["goes"]~append(g); end
  do e over p~asked; y = self~definition(e); if y == .nil then iterate; if y["data"] \== .nil then if y["data"]["fields"] \== .nil then do c over y["data"]["fields"]~allItems; if c~string == "SPECIAL" then x["special"] = .true; end; end
  return .RulesDuty~look(x)
/* in: definition, version, digest of a process in a stage */
::method processIn private
  use strict arg name, stage
  h = self~book~load("PH|" || name); if h == .nil then return self~failed("NOT_FOUND", "no process" name)
  if wordpos(stage, self~stages) = 0 then return self~failed("INVALID_ARGUMENT", "a stage is dev, live or prod")
  if \h["stages"]~hasIndex(stage) then return self~failed("NOT_FOUND", "nothing of" name "is in" stage)
  k = h["stages"][stage]~string; x = self~book~load("P|" || name || "|" || k); if x == .nil then return self~failed("INTERNAL", "version" k "of" name "is missing")
  if .RulesBook~digest(.RulesSay~json(x["definition"])) \== x["digest"] then return self~failed("INTERNAL", "version" k "of" name "is not what was put: its digest differs")
  x["version"] = k; return x
::method promoteProcess
  use strict arg name, to, reason
  i = wordpos(to, self~stages); if i < 2 then return self~failed("INVALID_ARGUMENT", "promote to live or to prod")
  x = self~processIn(name, word(self~stages, i - 1)); if self~bad(x) then return x
  p = .RulesProcess~new(x["definition"], .RulesSight~new(self, to)); if p~problem \== "" then return self~failed("CONFLICT", "it cannot go to" to || ":" p~problem)
  list = self~processDuty(p, x["definition"]); no = .array~new; do f over list; if f["severity"] == "ERROR" then no~append(f); end
  if no~items > 0 then do; e = self~failed("CONFLICT", "it may not go to" to || ":" no[1]["message"]); e["findings"] = no; return e; end
  h = self~book~load("PH|" || name); if h["stages"]~hasIndex(to) then if h["stages"][to]~string == x["version"] then return self~failed("CONFLICT", "version" x["version"] "is in" to "already")
  h["stages"][to] = .RulesSay~num(x["version"]); m = .array~new; if h["moves"] \== .nil then m = h["moves"]; y = .directory~new; y["to"] = to; y["version"] = .RulesSay~num(x["version"]); y["by"] = self~by; y["at"] = self~now; y["reason"] = reason; m~append(y); h["moves"] = m
  if \self~book~save("PH|" || name, h) then return self~failed("INTERNAL", "the process could not be moved")
  r = .directory~new; r["process"] = name; r["stage"] = to; r["version"] = .RulesSay~num(x["version"]); r["digest"] = x["digest"]; r["findings"] = list; return r
::method processOf
  use strict arg name, stage
  if name == "" then do; a = .array~new; do e over self~book~storeOf~entries; if e["key"]~left(3) == "PH|" then do; y = .directory~new; y["process"] = e["key"]~substr(4); y["stages"] = self~book~load(e["key"])["stages"]; a~append(y); end; end; r = .directory~new; r["processes"] = a; return r; end
  if stage == "" then stage = "prod"; x = self~processIn(name, stage); if self~bad(x) then return x
  p = .RulesProcess~new(x["definition"], .RulesSight~new(self, stage)); r = .directory~new; r["process"] = name; r["stage"] = stage; r["version"] = .RulesSay~num(x["version"]); r["digest"] = x["digest"]; r["definition"] = x["definition"]; r["findings"] = .array~new; r["whoGetsWhat"] = .array~new
  if p~problem \== "" then r["findings"]~append(.RulesEndpoint~finding("ERROR", "PROCESS", "", p~problem)); else do; r["findings"] = self~processDuty(p, x["definition"]); r["whoGetsWhat"] = self~flow(p); end
  return r

/* the results of an endpoint and what it takes: for RulesProcess */
::method sight
  use strict arg name, stage
  if \.RulesBook~goodName(name) then return .nil
  if stage == "" then do; n = self~book~load("N|" || name); if n == .nil then return .nil; stage = "dev"; if \n["stages"]~hasIndex("dev") then return self~failed("CONFLICT", name "was never released: release it to dev first"); end
  w = self~open(name, stage, "", ""); if self~bad(w) then return w
  e = w["endpoint"]; d = .directory~new; d["names"] = e~outputs; d["fields"] = e~output; d["needs"] = w["record"]["required"]; d["takes"] = .array~new
  if w["record"]["definition"]["parameters"] \== .nil then do p over w["record"]["definition"]["parameters"]; d["takes"]~append(p["name"]~string); end
  return d

/* does this process change something? One that is not there does not */
::method changes
  use strict arg name, stage
  if stage == "" then stage = "prod"
  x = self~processIn(name, stage); if self~bad(x) then return .false
  do s over x["definition"]["steps"]; if s["do"] \== .nil then return .true; end
  return .false

/* ---- a run ---- */
/* key: the customer's own name for this run, for example an order number. The
   same key changes something once, even when it is sent again */
::method runProcess
  use strict arg name, text, stage, key = "", try = .false
  if stage == "" then stage = "prod"
  x = self~processIn(name, stage); if self~bad(x) then return x
  p = .RulesProcess~new(x["definition"], .RulesSight~new(self, stage)); if p~problem \== "" then return self~failed("CONFLICT", "the process does not hold together any more:" p~problem)
  g = self~json(text, "parameters"); if self~bad(g) then return g
  r = .directory~new; r["process"] = name; r["stage"] = stage; r["version"] = .RulesSay~num(x["version"]); r["digest"] = x["digest"]; r["steps"] = .array~new; r["invalid"] = .array~new
  all = .directory~new
  do n over g~allIndexes~sort; if \p~names~hasItem(n) then do; r["invalid"]~append(self~fault(n, "is not a parameter of this process")); iterate; end
    if g[n] == .nil then iterate; f = p~fields["input." || n]; v = f~given(.RulesSay~rawList(g[n])); if v[1] \== "OK" then r["invalid"]~append(self~fault(n, v[2])); else all["input." || n] = .RulesSay~value(f, v[2])
    if f~type == "ROWS" then do c over f~extra~sort; if r["ignored"] == .nil then r["ignored"] = .array~new; r["ignored"]~append(n || "." || c); end; end
  do n over p~required; if \all~hasIndex("input." || n) then do; seen = .false; do y over r["invalid"]; if y["field"] == n then seen = .true; end; if \seen then r["invalid"]~append(self~fault(n, "is required")); end; end
  if r["invalid"]~items > 0 then do; r["status"] = "INVALID"; if \try then self~chainNot(p, r, x); return r; end
  if key~length > 200 then return self~failed("INVALID_ARGUMENT", "key is longer than 200 characters")
  z = .directory~new; z["all"] = all; z["next"] = 1; z["log"] = r["steps"]; z["decisions"] = .array~new; z["did"] = .array~new; z["key"] = key; z["run"] = .RulesReceipt~chance(16)
  return self~onward(p, r, z, x, try)
/* go on after a person. state: what WAITING gave; answer: one of its answers */
::method continueProcess
  use strict arg text, answer, reason = "", person = ""
  if self~agent \== "" then return self~failed("INVALID_ARGUMENT", "this step waits for a person, and an agent may not answer it")
  s = .RulesReceipt~open(self~book, "state", text); if self~bad(s) then return s
  if s["until"] < self~now then return self~failed("CONFLICT", "it waited until" s["until"] || ". Start it again")
  x = self~book~load("P|" || s["process"] || "|" || s["version"]~string); if x == .nil then return self~failed("INTERNAL", "the version of the process is missing"); if x["digest"] \== s["digest"] then return self~failed("INTERNAL", "the version of the process was changed"); x["version"] = s["version"]~string
  p = .RulesProcess~new(x["definition"], .RulesSight~new(self, s["stage"])); if p~problem \== "" then return self~failed("CONFLICT", "the process does not hold together any more:" p~problem)
  step = p~steps[s["next"]~string]; f = p~fields[step["id"] || ".answer"]; v = f~read(.JsonString~new(answer)); if v[1] \== "OK" then return self~failed("INVALID_ARGUMENT", "the answer:" v[2])
  used = "U2|" || s["nonce"]; if self~book~load(used) \== .nil then return self~failed("CONFLICT", "this state went on already"); m = .directory~new; m["at"] = self~now; if \self~book~save(used, m) then return self~failed("INTERNAL", "the state could not be marked as used")
  r = .directory~new; r["process"] = s["process"]; r["stage"] = s["stage"]; r["version"] = s["version"]; r["digest"] = s["digest"]; r["steps"] = s["log"]
  z = .directory~new; do k over .array~of("all", "log", "decisions", "did", "key", "run"); z[k] = s[k]; end; z["next"] = s["next"]~string
  y = .directory~new; y["step"] = step["id"]; y["kind"] = "person"; y["gave"] = .directory~new; y["gave"]["answer"] = answer; y["by"] = self~by; if person \== "" then y["person"] = person; if reason \== "" then y["why"] = reason; z["log"]~append(y); z["all"][step["id"] || ".answer"] = answer
  if \step["go"]~hasItem(.RulesSay~json(answer)) then return self~ended(p, r, z, x, "STOPPED", step["id"], "the person answered" answer)
  z["next"] = z["next"] + 1; return self~onward(p, r, z, x, .false)

::method onward private
  use strict arg p, r, z, x, try
  known = .directory~new      /* what was sent, as the receipt holds it: steps that ask the same endpoint about the same basket read it once */
  do i = z["next"] to p~steps~items
    s = p~steps[i]; id = s["id"]; kind = s["kind"]; v = .RulesProcess~given(s, z["all"]); y = .directory~new; y["step"] = id; y["kind"] = kind; z["log"]~append(y)
    select
      when kind == "ask" then do
        q = self~class~new(self~book~storeOf, self~now, self~by, .array~of("process" r["process"])); q~answerer = self~answerer; q~effort = self~effort
        n = 0; do k = i to p~steps~items; if p~steps[k]["kind"] == "ask" then n = n + 1; end; if self~answerer \== .nil then if self~answerer~hasMethod("hurry=") then self~answerer~hurry = n > 1
        sent = .RulesSay~json(v); a = q~call(s["step"]["ask"]~string, sent, "", r["stage"]); self~did("evaluated", q~work["evaluated"]); y["endpoint"] = s["step"]["ask"]~string
        if self~waiting then do; r["status"] = "WAITING_FOR_ANSWER"; return r; end
        if self~bad(a) then do; y["why"] = a["detail"]; return self~ended(p, r, z, x, "COULD_NOT_CHECK", id, a["detail"], try); end
        y["release"] = a["release"]; y["status"] = a["status"]; y["gave"] = a["result"]; y["because"] = .array~new; do b over a["because"]; y["because"]~append(b["rule"] || ".r" || b["revision"]~string); end
        if a["status"] \== "DECIDED" | \a["result"]~hasIndex(s["by"]) then return self~ended(p, r, z, x, "COULD_NOT_CHECK", id, s["step"]["ask"]~string "gave no decision (" || a["status"] || ")", try)
        self~did("decisions"); w = self~open(a["endpoint"], "", a["release"], ""); key = a["endpoint"] || "00"x || a["release"] || "00"x || sent
        if known~hasIndex(key) then do; g = self~factsFor(w, a, .directory~new); g["parameters"] = known[key]; end; else do; g = self~factsFor(w, a, .RulesDecide~new(w["endpoint"])~facts(.json~new~fromJson(sent))["facts"]); known[key] = g["parameters"]; end; z["decisions"]~append(g)
        do o over a["result"]~allIndexes; z["all"][id || "." || o] = a["result"][o]; end
        if \s["go"]~hasItem(.RulesSay~json(a["result"][s["by"]])) then return self~ended(p, r, z, x, "STOPPED", id, s["by"] "is" self~words(a["result"][s["by"]]), try)
      end
      when kind == "person" then do
        if try then do; y["waits"] = s["step"]["person"]; r["note"] = "a try stops where a person is asked"; return self~ended(p, r, z, x, "WAITING", id, "", .true); end
        d = date("S", date("B", self~today, "S") + s["days"], "B"); u = d~left(4) || "-" || d~substr(5, 2) || "-" || d~right(2) || self~now~substr(11)
        t = .directory~new; do k over .array~of("all", "decisions", "did", "key", "run"); t[k] = z[k]; end; t["log"] = z["log"]~section(1, z["log"]~items - 1); t["next"] = .RulesSay~num(i); t["process"] = r["process"]; t["stage"] = r["stage"]; t["version"] = r["version"]; t["digest"] = r["digest"]; t["until"] = u; t["nonce"] = .RulesReceipt~chance(16)
        r["status"] = "WAITING"; r["at"] = id; r["person"] = .directory~new; r["person"]["question"] = s["step"]["person"]; r["person"]["answers"] = p~fields[id || ".answer"]~values; r["person"]["sees"] = v; r["until"] = u; r["state"] = .RulesReceipt~seal(self~book, "state", t); return r
      end
      otherwise do
        u = .RulesGateway~addressOf(s["target"], r["stage"], v); y["target"] = s["step"][kind]~string
        if u~isA(.Array) then do; y["why"] = u[3]; return self~ended(p, r, z, x, self~word(z, "COULD_NOT_CHECK", kind), id, u[3], try); end
        k = .directory~new; k["target"] = y["target"]; k["url"] = u; k["credential"] = ""; if s["target"]["credential"] \== .nil then k["credential"] = s["target"]["credential"]~string; k["timeoutSeconds"] = 30; if s["target"]["timeoutSeconds"] \== .nil then k["timeoutSeconds"] = s["target"]["timeoutSeconds"]~string
        k["publicOnly"] = .true; k["followRedirects"] = .false; k["maxBody"] = 1048576; k["method"] = "GET"; k["body"] = ""; k["headers"] = .array~of(.array~of("accept", "application/json"))
        if kind == "do" then do
          b = .directory~new; do n over s["body"]; if v~hasIndex(n) then b[n] = v[n]; end; k["method"] = s["method"]; k["body"] = .RulesSay~json(b); k["headers"]~append(.array~of("content-type", "application/json"))
          same = z["run"]; if z["key"] \== "" then same = r["process"] || "|" || r["stage"] || "|" || z["key"]; same = .RulesBook~digest(same || "|" || id); k["headers"]~append(.array~of("idempotency-key", same))
          if try then do; y["wouldSend"] = .directory~new; y["wouldSend"]["method"] = k["method"]; y["wouldSend"]["target"] = y["target"]; y["wouldSend"]["body"] = b; return self~ended(p, r, z, x, "WOULD_DO", id, "every check passed; nothing was sent", .true); end
          if z["key"] \== "" then do; m = self~book~load("O|" || same); if m \== .nil then return self~ended(p, r, z, x, "ALREADY_SENT", id, "this key sent this step on" m["at"] || ". It is not sent again"); m = .directory~new; m["at"] = self~now; if \self~book~save("O|" || same, m) then return self~failed("INTERNAL", "the step could not be marked, and was not sent"); end
        end
        if self~carrier == .nil then do; y["why"] = "this node cannot carry calls yet"; return self~ended(p, r, z, x, self~word(z, "COULD_NOT_CHECK", kind), id, y["why"], try); end
        /* what was marked must be on the disk before anything is changed outside */
        if kind == "do" then if self~book~storeOf~hasMethod("commit") then if \self~book~storeOf~commit then return self~failed("INTERNAL", "the marks could not be written, so step" id "was not sent")
        c = self~carried(k); if c["ok"] then do; self~did("carried"); y["status"] = .RulesSay~num(c["status"]); g = .RulesProcess~taken(s, c["body"]); end; else g = .array~of("NONE", c["why"])
        if kind == "do" & c["acted"] == "YES" then do; z["did"]~append(id); if g[1] \== "OK" then do; y["why"] = g[2]; return self~ended(p, r, z, x, "PARTLY_DONE", id, "it was done, but its answer cannot be used:" g[2]); end; end
        else if kind == "do" then do; y["why"] = g[2]; if c["acted"] == "PERHAPS" then return self~ended(p, r, z, x, "UNSURE", id, "it may have been done:" c["why"] || ". Look before anything is sent again"); return self~ended(p, r, z, x, self~word(z, "", kind), id, c["why"]); end
        else if g[1] \== "OK" then do; y["why"] = g[2]; return self~ended(p, r, z, x, "COULD_NOT_CHECK", id, g[2], try); end
        y["gave"] = g[2]; do n over g[2]~allIndexes; z["all"][id || "." || n] = g[2][n]; end
      end
    end
  end
  return self~ended(p, r, z, x, "DONE", "", "", try)
::method word private
  use strict arg z, other, kind
  if kind == "get" then return other
  if z["did"]~items > 0 then return "PARTLY_DONE"
  return "NOT_DONE"
/* one call out: ok, status, body, why; acted: YES, NO or PERHAPS */
::method carried private
  use strict arg k
  d = .directory~new; d["ok"] = .false; d["status"] = 0; d["body"] = ""; d["acted"] = "PERHAPS"; d["why"] = "the target gave no answer that can be used"
  signal on syntax name broke
  g = self~carrier~carry(k)
  signal off syntax
  if \g~isA(.Directory) then return d
  if g["failed"] \== .nil then do; d["why"] = "the target gave no answer:" g["failed"]~string; if g["sent"] \== .nil then if g["sent"]~string == 0 then d["acted"] = "NO"; return d; end
  if g["status"] == .nil then return d; s = g["status"]~string; if \s~datatype("W") then return d; if s < 200 | s > 599 then return d
  d["status"] = s; if g["body"] \== .nil then d["body"] = g["body"]~string
  if s < 300 then do; d["acted"] = "YES"; if d["body"]~length > k["maxBody"] then do; d["why"] = "the answer is too long"; d["body"] = ""; return d; end; d["ok"] = .true; return d; end
  d["why"] = "the target answered" s; if s < 500 & s \= 408 then d["acted"] = "NO"; return d
broke:
  signal off syntax
  d["why"] = "the carrier stopped"; return d

/* the receipt of a chain that decided nothing */
::method chainNot private
  use strict arg p, r, x
  if \.RulesDuty~people(x["definition"]["data"]) then return
  c = .directory~new; c["receipt"] = "no-decision"; do k over .array~of("process", "stage", "version", "digest", "status"); c[k] = r[k]; end; c["at"] = self~now; c["nonce"] = .RulesReceipt~chance(16)
  if r["status"] == "INVALID" then do; names = .array~new; do y over r["invalid"]; n = y["field"]~string; if \p~names~hasItem(n) then n = "a name that is not known"; if \names~hasItem(n) then names~append(n); end; c["invalid"] = names; t = "not allowed:" names~makeString("L", ", "); end
  else do; c["step"] = r["at"]; t = "the step" r["at"] "could not be checked"; end
  c["says"] = "Nothing was decided. The reason:" t || "."; r["receipt"] = .RulesReceipt~seal(self~book, "receipt", c)
::method ended private
  use strict arg p, r, z, x, status, at, why, try = .false
  r["steps"] = z["log"]; r["status"] = status; if at \== "" then r["at"] = at; if why \== "" then r["why"] = why; r["done"] = z["did"]
  if status == "COULD_NOT_CHECK" & \try then do; self~chainNot(p, r, x); return r; end
  data = x["definition"]["data"]; if try | \.RulesDuty~people(data) | wordpos(status, "DONE STOPPED PARTLY_DONE UNSURE ALREADY_SENT NOT_DONE") = 0 | z["decisions"]~items = 0 then return r
  /* the notice: what the last decision rests on, and every value the chain used */
  t = ""; if x["definition"]["title"] \== .nil then t = x["definition"]["title"]~string; if t == "" then t = r["process"]
  why_ = .array~new; minds = .array~new; used = .array~new; guess = .array~new; hidden = .false; res = .array~new; last = z["decisions"]~lastItem
  if status == "STOPPED" then res~append("It was stopped:" why); else if status == "DONE" then res~append("Every check was passed"); else res~append("Every check was passed. Carrying it out is not finished")
  d = data~copy; do y over z["log"]; if y["kind"] == "person" & (status \== "STOPPED" | at == y["step"]) then d["decides"] = "PERSON"; end
  if status == "STOPPED" & d["decides"]~string == "PERSON" then do; person = .false; do y over z["log"]; if y["kind"] == "person" then person = .true; end; if \person then d["decides"] = "MACHINE"; end
  do g over z["decisions"]
    if status == "STOPPED" & g \== last then iterate
    w = self~open(g["endpoint"], "", g["release"], ""); if self~bad(w) then iterate; hide = .array~new; do o over .array~of(d, w["record"]["definition"]["data"]); if o \== .nil then if o["withhold"] \== .nil then do h over o["withhold"]; hide~append(h~string); end; end
    do id over g["rules"]; m = w["record"]["meta"][id]; if m == .nil then iterate; if hide~hasItem(m["rule"]) then do; hidden = .true; iterate; end; s = m["rule"]; if m["sentence"] \== .nil then s = m["sentence"]~string; if m["title"] \== .nil then s = m["title"]~string; if m["source"] \== .nil then s = s "(" || m["source"]~string || ")"; if \why_~hasItem(s) then why_~append(s); end
    do q over g["answers"]~allIndexes~sort; if g["answers"][q]["assumed"]~value then guess~append(w["questions"][q]~ask self~words(g["answers"][q]["value"])); else self~mind(minds, w["questions"][q]~ask, g["answers"][q]["by"]~string, g["answers"][q]["value"]); end
  end
  title = .directory~new; if x["definition"]["parameters"] \== .nil then do o over x["definition"]["parameters"]; if o["title"] \== .nil then title["input." || o["name"]~string] = o["title"]~string; end
  do i = 1 to z["log"]~items; s = p~steps[i]; do n over s["with"]~allIndexes~sort; f = s["with"][n]; if f~isA(.Directory) then iterate; if \z["all"]~hasIndex(f~string) then iterate; l = f~string; if title~hasIndex(l) then l = title[l]; else if l~left(6) == "input." then l = l~substr(7); l = l || ":" self~words(z["all"][f~string]); if \used~hasItem(l) then used~append(l); end; end
  c = .directory~new; c["receipt"] = "process"; do k over .array~of("process", "stage", "version", "digest", "status"); c[k] = r[k]; end; c["at"] = self~now; c["decisions"] = z["decisions"]; c["steps"] = z["log"]; c["nonce"] = .RulesReceipt~chance(16)
  c["notice"] = .RulesDuty~notice(d, t, self~today, res, used, why_, hidden, guess, minds); r["notice"] = c["notice"]; r["receipt"] = .RulesReceipt~seal(self~book, "receipt", c)
  return r

/* what a process may know of an endpoint: in a stage, or as it is being made */
::class RulesSight
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-23"
::method init
  expose desk stage
  use strict arg desk, stage
::method outputsOf
  expose desk stage
  use strict arg name
  return desk~sight(name, stage)
