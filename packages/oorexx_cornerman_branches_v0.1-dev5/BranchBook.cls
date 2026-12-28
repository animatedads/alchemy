/* BranchBook.cls -- explored thought branches: the ways that were looked at for one idea, and why each is open or closed.
 * An idea has possible plans; a plan has step options and requirements; blockers stand on any of them. What is recorded is
 * kept for good; whether a branch is open is worked out from it each time and is never typed in. It stands before Task SLAM,
 * which starts with a proposed plan (REQ-00015379, TB01-TB12).
 * Every method answers a directory: CODE (OK, EXISTS, or a refusal), ID, SAYS. No file, clock, network or shell in here.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::class BranchBook public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2026-12-27"
::constant LONGEST 300                  -- characters of one text
::constant KINDS "PLAN P OPTION S REQUIREMENT R BLOCKER B"
::constant OPERATIONS "PLAN OPTION REQUIREMENT BLOCK CHECK LIFT MEET ASIDE RECONSIDER WITHDRAW CHOOSE"
::attribute idea get
::attribute journal get                 -- what was done: directories N AT BY OP ARGS
::attribute most                         -- entries in one book, 500 unless the host says less
::attribute chosen get                  -- the draft for Task SLAM, or .nil
/* clock: an object that answers now, as text for the journal */
::method init
  expose idea nodes order journal clock counts chosen under upon
  use strict arg text, clock
  idea = self~clean(text)
  if idea == "" then raise syntax 93.900 array("an idea needs a text")
  nodes = .directory~new; order = .array~new; journal = .array~new; counts = .directory~new; chosen = .nil; self~most = 500
  under = .directory~new; upon = .directory~new       -- what is right under an entry, and the blockers on it: ids in their order
/* ---- the one way in: every change goes through here and into the journal (TB12) ---- */
::method do
  expose journal clock
  use strict arg by, op, args
  return self~perform(by, op, args, clock~now)
::method perform private
  expose journal
  use strict arg by, op, args, at
  op = op~upper; by = self~clean(by)
  if by == "" then return self~no("INVALID", "an entry needs its author")
  if wordPos(op, self~OPERATIONS) = 0 then return self~no("INVALID", "no such operation:" op)
  a = .array~new; do i = 1 to args~last; if args[i] == .nil then a[i] = ""; else a[i] = self~clean(args[i]); end
  do i = 1 to a~items; if a[i]~length > self~LONGEST then return self~no("TOO_LONG", "at most" self~LONGEST "characters; this has" a[i]~length); end
  n = journal~items + 1
  r = self~send("op" || op, a, n, by)
  if r["CODE"] \== "OK" then return r
  e = .directory~new; e["N"] = n; e["AT"] = at; e["BY"] = by; e["OP"] = op; e["ARGS"] = a
  journal~append(e); r["STEP"] = n
  return r
/* ---- entries ---- */
::method opPlan private                 -- text
  use strict arg a, n, by
  return self~add("PLAN", .nil, "", self~at(a, 1), n, by)
::method opOption private               -- parent, step name or "", text
  use strict arg a, n, by
  return self~add("OPTION", self~at(a, 1), self~at(a, 2), self~at(a, 3), n, by)
::method opRequirement private          -- parent, text
  use strict arg a, n, by
  return self~add("REQUIREMENT", self~at(a, 1), "", self~at(a, 2), n, by)
::method listed private                 -- puts an id into one of the two indexes
  use strict arg index, at, id
  if at == "" then at = "."
  if index[at] == .nil then index[at] = .array~new
  index[at]~append(id)
::method add private
  expose nodes order counts under
  use strict arg kind, parent, step, text, n, by
  if text == "" then return self~no("INVALID", "it needs a text")
  up = ""
  if parent \== .nil then do
    if parent == "" then return self~no("INVALID", "say which plan or option it belongs to")
    p = nodes[parent]; if p == .nil then return self~no("NOT_FOUND", "there is no" parent)
    if wordPos(p["KIND"], "PLAN OPTION") = 0 then return self~no("INVALID", kind~lower "goes under a plan or an option, not under" parent)
    if self~gone(p) then return self~no("INVALID", parent "was withdrawn")
    up = parent
  end
  do id over order                      -- TB07: been there
    x = nodes[id]
    if x["KIND"] == kind & x["UNDER"] == up & \self~gone(x) then if self~key(x["TEXT"]) == self~key(text) & (kind \== "OPTION" | self~key(x["STEP"]) == self~key(step)) then return self~been(x)
  end
  if order~items >= self~most then return self~no("FULL", "a book holds" self~most "entries")
  x = .directory~new; x["KIND"] = kind; x["UNDER"] = up; x["STEP"] = step; x["TEXT"] = text; x["BY"] = by; x["N"] = n; x["NOTE"] = ""
  x["ASIDE"] = ""; x["WITHDRAWN"] = ""; x["MET"] = ""
  id = self~name(kind); x["ID"] = id; nodes[id] = x; order~append(id); self~listed(under, up, id)
  return self~yes(id, id "is noted.")
::method been private
  use strict arg x
  r = self~no("EXISTS", x["ID"] "is that already:" self~stateWords(x["ID"]))
  r["ID"] = x["ID"]
  return r
/* a blocker. BASIS: TESTED with what showed it, TOLD with who said it, GUESSED. Only the first two close a branch (TB03) */
::method opBlock private                -- targets with blanks between, text, basis, source
  expose nodes order upon
  use strict arg a, n, by
  text = self~at(a, 2); basis = self~at(a, 3)~upper; source = self~at(a, 4)
  bad = self~basis(basis, source, .true); if bad \== "" then return self~no("INVALID", bad)
  if text == "" then return self~no("INVALID", "it needs a text")
  on = .array~new
  do t over self~at(a, 1)~makeArray(" ")
    if t == "" then iterate
    x = nodes[t]; if x == .nil then return self~no("NOT_FOUND", "there is no" t)
    if x["KIND"] == "BLOCKER" then return self~no("INVALID", "a blocker cannot stand on a blocker:" t)
    if self~gone(x) then return self~no("INVALID", t "was withdrawn")
    if x["MET"] \== "" & basis \== "GUESSED" then return self~no("CONFLICT", t "is met:" x["MET"] || ". Withdraw one of the two")
    if \on~hasItem(t) then on~append(t)
  end
  if on~items = 0 then return self~no("INVALID", "say on which plan, option or requirement it stands")
  do id over order                      -- the same blocker once, on as many branches as it holds up (TB04)
    x = nodes[id]
    if x["KIND"] \== "BLOCKER" then iterate
    if self~gone(x) | self~key(x["TEXT"]) \== self~key(text) then iterate
    new = .array~new; do t over on; if \x["ON"]~hasItem(t) then new~append(t); end
    if new~items = 0 then return self~been(x)
    do t over new; x["ON"]~append(t); self~listed(upon, t, id); end
    return self~yes(id, id "is that blocker already. It now stands on" new~makeString("L", " and ") "too, and it is" self~blockerWords(x) || ".")
  end
  if order~items >= self~most then return self~no("FULL", "a book holds" self~most "entries")
  x = .directory~new; x["KIND"] = "BLOCKER"; x["UNDER"] = ""; x["STEP"] = ""; x["TEXT"] = text; x["BY"] = by; x["N"] = n; x["NOTE"] = ""
  x["ASIDE"] = ""; x["WITHDRAWN"] = ""; x["MET"] = ""; x["ON"] = on; x["BASIS"] = basis; x["SOURCE"] = source; x["LIFTED"] = ""
  id = self~name("BLOCKER"); x["ID"] = id; nodes[id] = x; order~append(id); do t over on; self~listed(upon, t, id); end
  w = ""; if basis == "GUESSED" then w = " It is a guess, so it closes nothing until somebody checks it."
  return self~yes(id, id "stands on" on~makeString("L", " and ") || "." || w)
::method opCheck private                -- blocker, TESTED or TOLD, source: it does stand (again)
  use strict arg a, n, by
  x = self~blocker(self~at(a, 1)); if x~isA(.string) then return self~no("NOT_FOUND", x)
  bad = self~basis(self~at(a, 2)~upper, self~at(a, 3), .false); if bad \== "" then return self~no("INVALID", bad)
  x["BASIS"] = self~at(a, 2)~upper; x["SOURCE"] = self~at(a, 3); x["LIFTED"] = ""
  return self~yes(x["ID"], x["ID"] "stands:" self~blockerWords(x) || ".")
::method opLift private                 -- blocker, TESTED or TOLD, source, why
  use strict arg a, n, by
  x = self~blocker(self~at(a, 1)); if x~isA(.string) then return self~no("NOT_FOUND", x)
  if x["LIFTED"] \== "" then return self~no("INVALID", x["ID"] "is lifted already:" x["LIFTED"])
  bad = self~basis(self~at(a, 2)~upper, self~at(a, 3), .false); if bad \== "" then return self~no("INVALID", bad)
  if self~at(a, 4) == "" then return self~no("INVALID", "say why it no longer stands")
  x["LIFTED"] = self~at(a, 4) "(" || self~at(a, 2)~lower || ":" self~at(a, 3) || ")"
  o = .array~new; do t over x["ON"]; if self~state(t) == "OPEN" then o~append(t); end
  w = ""; if o~items > 0 then w = " Open now:" o~makeString("L", " ") || "."
  return self~yes(x["ID"], x["ID"] "is lifted." || w)
::method blocker private
  expose nodes
  use strict arg id
  x = nodes[id]; if x == .nil then return "there is no" id
  if x["KIND"] \== "BLOCKER" then return id "is not a blocker"
  if self~gone(x) then return id "was withdrawn"
  return x
::method opMeet private                 -- requirement, TESTED or TOLD, source
  expose nodes
  use strict arg a, n, by
  id = self~at(a, 1); x = nodes[id]; if x == .nil then return self~no("NOT_FOUND", "there is no" id)
  if x["KIND"] \== "REQUIREMENT" then return self~no("INVALID", id "is not a requirement")
  if self~gone(x) then return self~no("INVALID", id "was withdrawn")
  bad = self~basis(self~at(a, 2)~upper, self~at(a, 3), .false); if bad \== "" then return self~no("INVALID", bad)
  do b over self~blockersOn(id); if b["BASIS"] \== "GUESSED" then return self~no("CONFLICT", b["ID"] "stands on it:" b["TEXT"] || ". Lift that first"); end
  x["MET"] = self~at(a, 2)~lower || ":" self~at(a, 3)
  return self~yes(id, id "is met.")
::method opAside private                -- id, why: we prefer not to (TB06)
  expose nodes
  use strict arg a, n, by
  x = self~branch(self~at(a, 1)); if x~isA(.string) then return self~no("INVALID", x)
  if self~at(a, 2) == "" then return self~no("INVALID", "say why it is set aside")
  x["ASIDE"] = self~at(a, 2)
  return self~yes(x["ID"], x["ID"] "is set aside.")
::method opReconsider private           -- id, why
  use strict arg a, n, by
  x = self~branch(self~at(a, 1)); if x~isA(.string) then return self~no("INVALID", x)
  if x["ASIDE"] == "" then return self~no("INVALID", x["ID"] "is not set aside")
  if self~at(a, 2) == "" then return self~no("INVALID", "say why it is taken up again")
  x["ASIDE"] = ""
  return self~yes(x["ID"], x["ID"] "is taken up again. It is" self~state(x["ID"]) || ".")
::method branch private
  expose nodes
  use strict arg id
  x = nodes[id]; if x == .nil then return "there is no" id
  if wordPos(x["KIND"], "PLAN OPTION") = 0 then return id "is neither a plan nor an option"
  if self~gone(x) then return id "was withdrawn"
  return x
::method opWithdraw private             -- id, why: it should not have been entered; it stays in the journal
  expose nodes
  use strict arg a, n, by
  id = self~at(a, 1); x = nodes[id]; if x == .nil then return self~no("NOT_FOUND", "there is no" id)
  if self~gone(x) then return self~no("INVALID", id "was withdrawn already")
  if self~at(a, 2) == "" then return self~no("INVALID", "say why it is withdrawn")
  x["WITHDRAWN"] = self~at(a, 2)
  return self~yes(id, id "is withdrawn. The journal keeps it.")
/* ---- how it stands: worked out, never typed in (TB02) ----
   assume: blockers taken as LIFTED or TESTED for a moment, id -> word. It also remembers what was worked out ("#" id),
   so it is good for one question only and never kept */
::method state
  use strict arg id = "", assume = (.directory~new)
  s = assume["#" || id]; if s \== .nil then return s
  s = self~worked(id, assume); assume["#" || id] = s
  return s
::method worked private
  expose nodes
  use strict arg id, assume
  if id == "" then return self~best(self~below("", "PLAN"), assume)
  x = nodes[id]; if x == .nil then return ""
  if self~gone(x) then return "WITHDRAWN"
  if x["KIND"] == "BLOCKER" then return self~standing(x, assume)
  all = .array~new
  do b over self~allBlockersOn(id)
    s = self~standing(b, assume)
    if s == "STANDS" then all~append("BLOCKED"); if s == "GUESSED" then all~append("DOUBT")
  end
  if x["ASIDE"] \== "" then all~append("ASIDE")
  if x["KIND"] == "REQUIREMENT" then if x["MET"] \== "" then return "MET"
  do r over self~below(id, "REQUIREMENT"); s = self~state(r, assume); if s \== "MET" & s \== "NEEDED" then all~append(s); end
  do list over self~steps(id); all~append(self~best(list, assume)); end
  worst = "OPEN"
  do s over .array~of("BLOCKED", "ASIDE", "DOUBT"); if all~hasItem(s) then do; worst = s; leave; end; end
  if worst == "OPEN" & x["KIND"] == "REQUIREMENT" then return "NEEDED"
  return worst
::method best private                   -- alternatives: the best of them; none at all is open, nobody has looked yet
  use strict arg list, assume
  if list~items = 0 then return "OPEN"
  all = .array~new; do id over list; all~append(self~state(id, assume)); end
  do s over .array~of("OPEN", "DOUBT", "ASIDE"); if all~hasItem(s) then return s; end
  return "BLOCKED"
::method standing private
  use strict arg b, assume
  w = assume[b["ID"]]
  if w == "LIFTED" then return "LIFTED"
  if w == "TESTED" then return "STANDS"
  if b["LIFTED"] \== "" then return "LIFTED"
  if b["BASIS"] == "GUESSED" then return "GUESSED"
  return "STANDS"
::method below private                  -- the ids of one kind right under id, in the order they came
  expose nodes under
  use strict arg id, kind
  out = .array~new; if id == "" then id = "."
  if under[id] == .nil then return out
  do i over under[id]; x = nodes[i]; if x["KIND"] == kind & x["WITHDRAWN"] == "" then out~append(i); end
  return out
::method steps private                  -- the options under id, one array for each step, in the order of the steps
  expose nodes
  use strict arg id
  names = .array~new; out = .array~new
  do o over self~below(id, "OPTION")
    k = self~key(nodes[o]["STEP"]); i = names~index(k)
    if i == .nil then do; names~append(k); out~append(.array~of(o)); end; else out[i]~append(o)
  end
  return out
::method allBlockersOn private
  expose nodes upon
  use strict arg id
  out = .array~new; if upon[id] == .nil then return out
  do i over upon[id]; if nodes[i]["WITHDRAWN"] == "" then out~append(nodes[i]); end
  return out
::method blockersOn private             -- those not lifted
  use strict arg id
  out = .array~new; do x over self~allBlockersOn(id); if x["LIFTED"] == "" then out~append(x); end
  return out
::method gone private                   -- withdrawn, or under something withdrawn
  expose nodes
  use strict arg x
  do forever
    if x["WITHDRAWN"] \== "" then return .true
    if x["UNDER"] == "" then return .false
    x = nodes[x["UNDER"]]
  end
/* ---- what to do next (TB08, TB09) ---- */
::method next
  expose nodes order
  r = self~yes("", ""); r["CHECK"] = .array~new; r["LIFT"] = .array~new; r["STATE"] = self~state
  if self~below("", "PLAN")~items = 0 then do; r["SAYS"] = "There is no plan yet. Note a possible one."; return r; end
  weight = .array~new
  do id over order
    x = nodes[id]; if x["KIND"] \== "BLOCKER" then iterate; if self~gone(x) | x["LIFTED"] \== "" then iterate
    if x["BASIS"] \== "GUESSED" then do
      if r["STATE"] == "BLOCKED" then if self~state("", self~with(id, "LIFTED")) \== "BLOCKED" then r["LIFT"]~append(id)
      iterate
    end
    n = self~moved(x["ON"], self~with(id, "TESTED"), self~with(id, "LIFTED"))
    i = weight~items + 1; do while i > 1; if weight[i - 1][1] >= n then leave; i = i - 1; end
    if i = 1 then weight~insert(.array~of(n, id), .nil); else weight~insert(.array~of(n, id), i - 1)
  end
  do w over weight; r["CHECK"]~append(w[2]); end
  select
    when r["CHECK"]~items > 0 then do
      x = nodes[r["CHECK"][1]]; n = weight[1][1]; r["ID"] = x["ID"]
      b = "branches"; if n = 1 then b = "branch"
      r["SAYS"] = "Check" x["ID"] "first, it is a guess:" x["TEXT"] || ". The answer decides" n b || "."
    end
    when r["STATE"] == "BLOCKED" then do
      if r["LIFT"]~items = 0 then r["SAYS"] = "No way is left, and no single blocker would open one. Look for another plan, or ask the person."
      else do; t = ""; do id over r["LIFT"]; t = t || "; " || id nodes[id]["TEXT"]; end; r["SAYS"] = "No way is left. One of these would open one if it no longer stood:" t~substr(3) || "."; end
    end
    when r["STATE"] == "ASIDE" then r["SAYS"] = "What is left was set aside, not blocked. Take one up again, or look for another plan."
    otherwise do
      open = .array~new; need = .array~new
      do p over self~below("", "PLAN"); if self~state(p) \== "OPEN" then iterate; m = self~needs(p); open~append(p); if m~items > 0 then need~append(p "needs" m~makeString("L", ", ")); end
      r["SAYS"] = "Open:" open~makeString("L", " ") || "."; if need~items > 0 then r["SAYS"] = r["SAYS"] "Still to be met:" need~makeString("L", "; ") || "."
    end
  end
  return r
::method with private
  use strict arg id, word
  d = .directory~new; d[id] = word
  return d
::method moved private                  -- how many plans and options stand differently: only those it stands on and what is above them can
  expose nodes
  use strict arg on, one, two
  n = 0; look = .array~new
  do id over on; do while id \== ""; if \look~hasItem(id) then look~append(id); id = nodes[id]["UNDER"]; end; end
  do id over look; x = nodes[id]; if wordPos(x["KIND"], "PLAN OPTION") = 0 | self~gone(x) then iterate; if self~state(id, one) \== self~state(id, two) then n = n + 1; end
  return n
::method needs private                  -- requirements not met under id that are not under an option nobody has to take
  use strict arg id, only = .nil
  out = .array~new
  do r over self~below(id, "REQUIREMENT"); if self~state(r) \== "MET" then out~append(r); end
  do list over self~steps(id)
    do o over list; if only == .nil then do; if list~items > 1 then iterate; end; else if \only~hasItem(o) then iterate; out~appendAll(self~needs(o, only)); end
  end
  return out
/* ---- a plan is chosen: a draft for Task SLAM, with its holes (TB11) ---- */
::method opChoose private               -- plan, the options taken with blanks between
  expose nodes chosen
  use strict arg a, n, by
  id = self~at(a, 1); x = nodes[id]; if x == .nil then return self~no("NOT_FOUND", "there is no" id)
  if x["KIND"] \== "PLAN" | self~gone(x) then return self~no("INVALID", id "is not a plan")
  s = self~state(id); if s \== "OPEN" then return self~no(s, id "is" self~stateWords(id))
  want = self~at(a, 2)~makeArray(" "); take = .array~new; not = .array~new; steps = .array~new
  why = self~walk(id, want, take, not, steps); if why \== "" then return self~no("CHOOSE", why)
  do w over want; if w \== "" & \take~hasItem(w) then return self~no("INVALID", w "is not an option that" id "can take here"); end
  if steps~items = 0 then return self~no("EMPTY", id "has no steps yet")
  m = self~needs(id, take); if m~items > 0 then return self~no("NEEDED", "still to be met:" m~makeString("L", ", "))
  d = .directory~new; d["FOR"] = "cornerman.task-slam PLAN.PROPOSE"; d["PLAN"] = id; d["SCOPE"] = x["TEXT"]; d["STEPS"] = .array~new; d["NOT_TAKEN"] = not; last = ""
  do o over steps
    y = .directory~new; y["ID"] = o; y["TEXT"] = nodes[o]["TEXT"]; y["DEPENDS"] = .array~new; if last \== "" then y["DEPENDS"]~append(last)
    d["STEPS"]~append(y); last = o
  end
  d["MISSING"] = "REVISION PARENT_HASH BUDGET; for each step BUDGET MAX_ATTEMPTS LEASE_SECONDS MAX_SECONDS EFFECT TEST_TEMPLATE TEMPLATE_HASH"
  chosen = d
  w = "steps"; if steps~items = 1 then w = "step"
  r = self~yes(id, id "is chosen, with" steps~items w || ". It is a draft: Task SLAM still needs" d["MISSING"] || "."); r["DRAFT"] = d
  return r
::method walk private                   -- takes one open option for each step; more than one open is a choice to be made, not guessed
  expose nodes
  use strict arg id, want, take, not, steps
  do list over self~steps(id)
    open = .array~new; picked = .nil
    do o over list; if self~state(o) \== "OPEN" then iterate; open~append(o); if want~hasItem(o) then do; if picked \== .nil then return "both" picked "and" o "are for one step. Take one"; picked = o; end; end
    do o over list; if want~hasItem(o) & \open~hasItem(o) then return o "is" self~stateWords(o); end
    if picked == .nil then if open~items > 1 then return "more than one is open:" open~makeString("L", ", ") || ". Say which"; else picked = open[1]
    take~append(picked)
    do o over list; if o == picked then iterate; y = .directory~new; y["ID"] = o; y["TEXT"] = nodes[o]["TEXT"]; y["STATE"] = self~state(o); y["WHY"] = self~why(o); not~append(y); end
    if self~steps(picked)~items = 0 then steps~append(picked)
    else do; w = self~walk(picked, want, take, not, steps); if w \== "" then return w; end
  end
  return ""
/* the chosen plan may have met something since: "" or what */
::method stale
  expose chosen
  if chosen == .nil then return ""
  bad = .array~new
  do y over chosen["STEPS"]; if self~state(y["ID"]) \== "OPEN" then bad~append(y["ID"] "is" self~stateWords(y["ID"])); end
  if bad~items = 0 then if self~state(chosen["PLAN"]) \== "OPEN" then bad~append(chosen["PLAN"] "is" self~stateWords(chosen["PLAN"]))
  return bad~makeString("L", "; ")
/* ---- in words ---- */
::method stateWords
  use strict arg id
  s = self~state(id); w = self~why(id)
  t = s~lower; if s == "DOUBT" then t = "in doubt"; if s == "ASIDE" then t = "set aside"
  if w \== "" then t = t || "," w
  return t
::method why private                    -- what makes it so: its own reason first, else that of what is under it
  expose nodes
  use strict arg id
  x = nodes[id]; s = self~state(id)
  if x["KIND"] == "BLOCKER" then return self~blockerWords(x)
  if s == "MET" then return x["MET"]
  if s == "ASIDE" & x["ASIDE"] \== "" then return x["ASIDE"]
  if wordPos(s, "BLOCKED DOUBT ASIDE") = 0 then return ""
  o = .array~new
  do b over self~blockersOn(id); if s == "BLOCKED" & b["BASIS"] \== "GUESSED" | s == "DOUBT" & b["BASIS"] == "GUESSED" then o~append(b["ID"] b["TEXT"]); end
  if o~items = 0 then do
    do r over self~below(id, "REQUIREMENT"); if self~state(r) == s then o~append(r":" self~why(r)); end
    do list over self~steps(id); if self~best(list, .directory~new) == s then do k over list; if self~state(k) == s then o~append(k":" self~why(k)); end; end
  end
  return o~makeString("L", "; ")
::method blockerWords private
  use strict arg x
  if x["LIFTED"] \== "" then return "lifted," x["LIFTED"]
  if x["BASIS"] == "GUESSED" then return "a guess, not checked"
  return x["BASIS"]~lower || ":" x["SOURCE"]
/* the tree in Tom's form. brief: a closed branch is one line, with its reason */
::method show
  expose idea nodes
  use strict arg brief = .false
  out = .array~of("Idea:" idea "[" || self~word(self~state) || "]")
  do p over self~below("", "PLAN"); self~showOne(p, 1, brief, out); end
  s = self~stale; if s \== "" then out~append("The chosen plan no longer stands:" s || ".")
  return out~makeString("L", "0a"x)
::method showOne private
  expose nodes
  use strict arg id, depth, brief, out
  x = nodes[id]; s = self~state(id); step = ""; if x["STEP"] \== "" then step = x["STEP"] || ":"
  t = "-"~copies(depth) id step; t = t~strip x["TEXT"] "[" || self~word(s) || "]"
  if x["KIND"] == "REQUIREMENT" then t = "-"~copies(depth) id "needs:" x["TEXT"] "[" || self~word(s) || "]"
  if x["ASIDE"] \== "" then t = t "(" || x["ASIDE"] || ")"
  if s == "MET" then t = t "(" || x["MET"] || ")"
  if brief & s == "BLOCKED" then do; out~append(t self~why(id)); return; end
  out~append(t)
  do b over self~allBlockersOn(id); if brief & b["LIFTED"] \== "" then iterate; out~append("-"~copies(depth + 1) b["ID"] "blocker:" b["TEXT"] "(" || self~blockerWords(b) || ")"); end
  do r over self~below(id, "REQUIREMENT"); self~showOne(r, depth + 1, brief, out); end
  do list over self~steps(id); do o over list; self~showOne(o, depth + 1, brief, out); end; end
/* the tree entry by entry, for a program that draws it: DEPTH ID KIND STEP TEXT STATE WHY BY N, each under the one it belongs to */
::method parts
  out = .array~new
  do p over self~below("", "PLAN"); self~partsOf(p, 1, out); end
  return out
::method partsOf private
  expose nodes
  use strict arg id, depth, out
  out~append(self~part(nodes[id], depth, self~word(self~state(id)), self~why(id)))
  do b over self~allBlockersOn(id)
    s = "stands"; if b["BASIS"] == "GUESSED" then s = "a guess"; if b["LIFTED"] \== "" then s = "lifted"
    out~append(self~part(b, depth + 1, s, self~blockerWords(b)))
  end
  do r over self~below(id, "REQUIREMENT"); self~partsOf(r, depth + 1, out); end
  do list over self~steps(id); do o over list; self~partsOf(o, depth + 1, out); end; end
::method part private
  use strict arg x, depth, state, why
  d = .directory~new; d["DEPTH"] = depth; d["STATE"] = state; d["WHY"] = why
  do k over .array~of("ID", "KIND", "STEP", "TEXT", "BY", "N"); d[k] = x[k]; end
  return d
::method word private
  use strict arg s
  if s == "DOUBT" then return "in doubt"; if s == "ASIDE" then return "set aside"
  return s~lower
/* ---- the journal as lines, and back (TB12) ---- */
/* for a program that carries results over: the text of an entry that was not withdrawn, or .nil */
::method textOf
  expose nodes
  use strict arg id
  x = nodes[id]; if x == .nil then return .nil
  if self~gone(x) then return .nil
  return x["TEXT"]
::method same                           -- are two texts the same words? As in "been there"
  use strict arg a, b
  return self~key(self~clean(a)) == self~key(self~clean(b))
/* the blocker that was noted on STEP before with this text and source, whatever became of it since; "" when there was none (BE05) */
::method told
  expose journal nodes order
  use strict arg step, text, source
  hit = .false
  do e over journal
    if e["OP"] \== "BLOCK" then iterate
    a = e["ARGS"]
    if wordPos(step, self~at(a, 1)) > 0 & self~same(self~at(a, 2), text) & self~at(a, 4) == self~clean(source) then hit = .true
  end
  if \hit then return ""
  found = ""
  do id over order; x = nodes[id]; if x["KIND"] == "BLOCKER" then if x["ON"]~hasItem(step) & self~same(x["TEXT"], text) then found = id; end
  return found
::method lines
  expose idea journal
  out = .array~of("branches/1" || "09"x || self~packed(idea))
  do e over journal
    t = e["N"] || "09"x || self~packed(e["AT"]) || "09"x || self~packed(e["BY"]) || "09"x || e["OP"]
    do i = 1 to e["ARGS"]~items; t = t || "09"x || self~packed(e["ARGS"][i]); end
    out~append(t)
  end
  return out
::method load class                     -- raises 93.900 when a line is not what the book itself would have written
  use strict arg lines, clock
  parse value lines[1] with form "09"x text
  if form \== "branches/1" then raise syntax 93.900 array("not a journal of branches")
  b = self~new(self~unpacked(text), clock)
  do i = 2 to lines~items
    parse value lines[i] with n "09"x at "09"x by "09"x op "09"x rest
    if n \== (i - 1)~string then raise syntax 93.900 array("line" i "of the journal is out of order")
    a = .array~new; do while rest \== ""; parse var rest one "09"x rest; a~append(self~unpacked(one)); end
    r = b~again(self~unpacked(by), op, a, self~unpacked(at))
    if r["CODE"] \== "OK" then raise syntax 93.900 array("line" i "of the journal cannot be done again:" r["SAYS"])
  end
  return b
::method again                          -- for load only: the entry with its own time
  use strict arg by, op, args, at
  return self~perform(by, op, args, at)
::method packed private                 -- an empty field is written, so that none moves up
  use strict arg t
  if t == "" then return "\e"
  return t~string~changeStr("\", "\\")~changeStr("09"x, "\t")
::method unpacked class
  use strict arg t
  if t == "\e" then return ""
  return t~changeStr("\\", "00"x)~changeStr("\t", "09"x)~changeStr("00"x, "\")
/* ---- small things ---- */
::method at private
  use strict arg a, i
  if a[i] == .nil then return ""
  return a[i]
::method basis private
  use strict arg basis, source, guess
  if basis == "GUESSED" then if guess then return ""; else return "a guess settles nothing: say TESTED or TOLD, and by what or whom"
  if wordPos(basis, "TESTED TOLD") = 0 | basis == "" then return "say what it rests on: TESTED, TOLD" || copies(" or GUESSED", guess)
  if source == "" then return "say what showed it or who said it"
  return ""
::method key private                    -- the same words are the same branch, whatever the case and the punctuation
  use strict arg t
  o = ""; t = t~lower
  do i = 1 to t~words
    w = t~word(i)~strip("B", ".,;:!?'""()[]{}`*"); if w == "" then w = t~word(i)      -- "???" stays what it is
    if wordPos(w, "a an the") = 0 | t~words = 1 then o = o w
  end
  return o~strip
::method clean private                  -- one line, no control characters
  use strict arg t
  return t~string~translate(" ", xrange("00"x, "1f"x))~strip
::method name private
  expose counts
  use strict arg kind
  n = counts[kind]; if n == .nil then n = 0; n = n + 1; counts[kind] = n
  return self~KINDS~word(self~KINDS~wordPos(kind) + 1) || n
::method yes private
  use strict arg id, says
  r = .directory~new; r["CODE"] = "OK"; r["ID"] = id; r["SAYS"] = says
  return r
::method no private
  use strict arg code, says
  r = .directory~new; r["CODE"] = code; r["ID"] = ""; r["SAYS"] = says
  return r
