/* RulesCheck.cls -- are the rules of an endpoint compatible, and where do they
 *  say nothing? The allowed requests are walked field by field with the real
 *  rules. As soon as the fields known so far settle an output, everything
 *  below is settled too, so a large space needs few steps.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesJudge.cls"

/* One walk over cells for one output. */
::class RulesWalk public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-23"
::attribute boxes get        /* arrays of outcome, places by field, first facts, as-of */
::attribute steps get
::attribute stopped get
::attribute rough get        /* sampled fields that had to be opened */
::attribute samples get
::method init
  expose judge output cells order facts asOf boxes steps stopped rough limit watch samples base only
  /* only: the rules to hear, or .nil for all */
  use strict arg judge, output, cells, facts, asOf, limit, watch, only = .nil
  boxes = .array~new; steps = 0; stopped = .false; rough = .array~new; samples = 0; base = facts
  order = .array~new
  if cells~names~items > 0 then do i = 1 to cells~names~items; if cells~names[i] == cells~asOfName then order~append(i); end
  do i = 1 to cells~names~items; if cells~names[i] \== cells~asOfName then order~append(i); end
  places = .array~new
  do i = 1 to cells~names~items; a = .array~new; do k = 1 to cells~parts[i]~items; a~append(k); end; places[i] = a; end
  self~step(1, facts~copy, asOf, places)
  if stopped & only == .nil then self~sample

::method ask private
  expose judge output only
  if only == .nil then return judge~output(output)
  return judge~output(output, only)

::method step private
  expose judge output cells order boxes steps stopped rough limit watch
  use strict arg level, facts, asOf, places
  if stopped then return
  timed = .false; if level <= order~items then timed = cells~names[order[level]] == cells~asOfName
  if \timed then do
    steps = steps + 1
    if steps > limit | judge~tired then do; stopped = .true; return; end
    judge~request(facts, asOf); d = self~ask
    if d["status"] \== "UNKNOWN" | level > order~items then do
      if watch \== .nil then watch~seen(output, d)
      boxes~append(.array~of(d, places~copy, facts~copy, asOf)); return
    end
  end
  i = order[level]
  if cells~rough[i] & \rough~hasItem(cells~names[i]) then rough~append(cells~names[i])
  do k = 1 to cells~parts[i]~items while \stopped
    p = places~copy; p[i] = .array~of(k); v = cells~parts[i][k]~value; if cells~tied then if \cells~possible(p, i) then iterate
    if timed then self~step(level + 1, facts, v, p)
    else do; f = facts~copy; f[cells~names[i]] = v; self~step(level + 1, f, asOf, p); end
  end

/* too many cases: a fixed series of 1,500 others, the same on every run */
::method sample private
  expose judge output cells boxes samples watch asOf base
  seed = 20261223
  do n = 1 to 1500 until judge~tired
    f = base~copy; p = .array~new; when_ = asOf
    do i = 1 to cells~names~items
      seed = (seed * 48271) // 2147483647; k = seed // cells~parts[i]~items + 1; p[i] = .array~of(k)
      if cells~names[i] == cells~asOfName then when_ = cells~parts[i][k]~value; else f[cells~names[i]] = cells~parts[i][k]~value
    end
    if cells~tied then if \cells~possible(p) then iterate
    judge~request(f, when_); d = judge~output(output); samples = samples + 1
    if watch \== .nil then watch~seen(output, d)
    boxes~append(.array~of(d, p, f, when_))
  end

/* boxes that differ in one field only become one box, until none do */
::method merge class
  use strict arg list
  work = list
  if work~items = 0 then return work
  n = work[1][2]~items
  do until \again
    again = .false
    do i = 1 to n
      by = .directory~new; next = .array~new
      do b over work
        key = ""; do j = 1 to n; if j \= i then key = key || b[2][j]~makeString("L", ",") || ";"; end
        if by~hasIndex(key) then do
          a = by[key]; have = .set~new; do k over a[2][i]; have~put(k); end
          u = a[2][i]~copy; do k over b[2][i]; if \have~hasIndex(k) then u~append(k); end
          a[2][i] = u~sortWith(.NumericComparator~new); again = .true
        end
        else do; c = .array~of(b[1], b[2]~copy, b[3], b[4]); by[key] = c; next~append(c); end
      end
      work = next
    end
  end
  return work

/* ------------------------------------------------------------------------ */
::class RulesCheck public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-23"
::constant defaultLimit 20000
::constant maxRegions 25
/* what the check knows about a rule at work, collected as it walks */
::attribute spoke get
::attribute won get
::attribute maybe get          /* findings for which no rows were found */
::method init
  expose endpoint judge spoke won broken makers maybe
  use strict arg endpoint
  makers = .directory~new; maybe = .array~new
  judge = .RulesJudge~new(endpoint); spoke = .directory~new; won = .directory~new; broken = .false
::method seen
  expose spoke won broken
  use strict arg output, d
  do x over d["opinions"]; spoke[x[1]~id] = .true; end
  if d["status"] == "CONFLICT" | d["status"] == "FAILED" then broken = .true
  do w over d["winners"]; won[w] = .true; end

/* limit: how many steps a walk may take. asOf: the first day to look at.
   most: regions listed of one kind. first: steps for the walk of whole cases,
   before gaps and conflicts are looked for apart. */
::method run
  expose endpoint judge spoke won broken maybe
  use strict arg asOf, limit = (self~defaultLimit), most = (self~maxRegions), first = (self~defaultLimit), budget = 0
  out = .directory~new; found = .array~new; gaps = .array~new; proofs = .directory~new
  do p over endpoint~problems; found~append(p); end
  if found~items > 0 then do                                    /* rules that cannot be read cannot be compared */
    do o over endpoint~outputs; proofs[o] = self~proof("NOT_ANALYSED", "correct the errors first", 0); end
    return self~finish(out, found, gaps, proofs)
  end
  covered = .true; share = 0
  do o over endpoint~outputs
    uses = .array~new; givers = 0
    do u over endpoint~rules; if u~gives~hasItem(o) then do; givers = givers + 1; do x over judge~needs(u); if \uses~hasItem(x) then uses~append(x); end; end; end
    if givers = 0 then do
      if endpoint~otherwise~hasIndex(o) then sev = "NOTE"; else sev = "GAP"
      f = .RulesEndpoint~finding(sev, "NO_RULE", "", "no rule speaks to the output" o); f["output"] = o; found~append(f)
      if sev == "GAP" then gaps~append(self~whole(o))
      proofs[o] = self~proof("PROVED", "", 0); iterate
    end
    hard = .array~new; soft = .array~new; computes = .false
    do u over uses
      if u~computed~items > 0 then do; if u~gives~hasItem(o) then computes = .true; self~roots(u~computed, soft); end
      do n over u~reads; if endpoint~derived~hasIndex(n) then do; h = endpoint~byId[endpoint~derived[n][1]]; self~roots(h~computed, hard); end; end
      do n over u~loose; self~roots(.array~of(n), hard); end
    end
    names = self~ordered(uses); judge~limit = budget % (3 * endpoint~outputs~items); judge~spent = 0
    cells = .RulesCells~new(endpoint, names, uses, asOf, hard, soft)
    w = .RulesWalk~new(judge, o, cells, .directory~new, asOf, min(first, max(500, min(limit, 150000 % max(1, uses~items)))), self)
    why = .array~new; state = "PROVED"; clash = "PROVED"; relation = .false; boxes = w~boxes; tried = w~steps + w~samples; rough = w~rough; also = .array~new
    if w~stopped then do                                       /* too many cases: gaps and conflicts apart */
      state = "SAMPLED"; clash = "SAMPLED"; judge~spent = 0
      g = self~silent(o, cells, asOf, limit); tried = tried + g[2]
      if \g[3] then do
        state = "PROVED"; rough = g[4]; keep = .array~new
        do b over boxes; if b[1]["status"] \== "GAP" then keep~append(b); end
        boxes = keep~~appendAll(g[1])
      end
      else why~append("gaps: there are" cells~size "cases; the check settled" (w~steps + g[2]) "groups of them and then tried" w~samples "more")
      judge~spent = 0; part = self~apart(o, asOf, hard, soft, limit)
      if part \== .nil then do
        clash = "PROVED"; also = part[1]; tried = tried + part[2]; if part[3] then clash = "SAMPLED"
        keep = .array~new; do b over boxes; if b[1]["status"] == "GAP" then keep~append(b); end; boxes = keep
      end
      if clash \== "PROVED" then why~append("conflicts: only some of the" cells~size "cases were tried")
    end
    do n over rough; if endpoint~fields[n]~type == "RELATION" then relation = .true; end
    if rough~items > 0 then do; state = "SAMPLED"; clash = "SAMPLED"; why~append(rough~makeString("L", ", ") "is used in a calculation, against another field or as rows, so only samples of it were tried"); end
    if relation then do; state = "NOT_ANALYSED"; clash = "NOT_ANALYSED"; end
    if computes & clash == "PROVED" then do; clash = "SAMPLED"; why~append("a value that a rule computes was only sampled, so a conflict or a limit that depends on it could be missed"); end
    p = self~proof(state, why~makeString("L", ". "), tried); p["conflicts"] = clash
    p["cases"] = .RulesSay~num(cells~size); proofs[o] = p
    if state \== "PROVED" | w~stopped then covered = .false
    kinds = .directory~new; keys = .array~new
    do b over boxes
      d = b[1]; if d["status"] == "VALUE" then iterate
      s = d["status"] || "|"; if d["status"] \== "GAP" then s = s || d["winners"]~makeString("L", ",") || "|" || d["note"]
      if d["status"] == "CONFLICT" & \computes then s = s || self~said(d)
      if \kinds~hasIndex(s) then do; kinds[s] = .array~new; keys~append(s); end
      kinds[s]~append(b)
    end
    do s over keys; self~report(o, cells, kinds[s], state, clash, most, found, gaps, rough); end
    /* conflicts that were looked for rule by rule or pair by pair */
    do x over also; self~report(o, x[1], x[2], state, clash, most, found, gaps, x[3]); end
  end
  n = 0; do x over maybe
    p = proofs[x[1]]; kind = "proof"; if x[2] \== "GAP" then kind = "conflicts"; if p[kind] == "PROVED" then do; p[kind] = "SAMPLED"; t = "no rows were found that show" word("a~gap a~conflict", 1 + (kind \== "proof"))~translate(" ", "~") "which the check could not rule out"; if p["why"] == "" then p["why"] = t; else p["why"] = p["why"] || "." t; end; covered = .false
    n = n + 1; if n > most then leave; f = .RulesEndpoint~finding("NOTE", "MAYBE_" || x[2], "", x[1] || ":" x[3] "this:" x[4]["when"] || ". No rows for" x[4]["unsure"] "were found that are like that. If there can be such rows, a rule is needed"); f["output"] = x[1]; found~append(f)
  end
  /* rules and rows that do nothing */
  if broken then found~append(.RulesEndpoint~finding("NOTE", "USE_NOT_CHECKED", "", "rules and rows that do nothing are looked for when there is no conflict left"))
  else do u over endpoint~rules
    in_ = " in any allowed request"; if \covered then in_ = " in any request that was tried"
    if u~gives~items > 0 & \spoke~hasIndex(u~id) then do; found~append(.RulesEndpoint~finding("WARNING", "NEVER_SPEAKS", u~id, "the rule gives no opinion" || in_)); iterate; end
    if u~gives~items > 0 & \won~hasIndex(u~id) then found~append(.RulesEndpoint~finding("WARNING", "ALWAYS_OUTVOTED", u~id, "another rule decides every time" || in_))
    if u~language \== "DECISION-TABLE" then iterate
    used = judge~rowsUsed[u~id]; if used == .nil then iterate
    do row over u~validation~rows; if \used~hasIndex(row["ID"]) then found~append(.RulesEndpoint~finding("WARNING", "ROW_NEVER_USED", u~id, "row" row["ID"] "is never used" || in_, row["START"], row["LENGTH"])); end
  end
  return self~finish(out, found, gaps, proofs)

/* facts that no limit cuts exactly, for a request with missing facts: a
   computed value differs from case to case, so those are asked for */
::method hardFields
  expose endpoint
  use strict arg uses
  hard = .array~new
  do u over uses
    self~roots(u~computed, hard); self~roots(u~loose, hard)
    do n over u~reads; if endpoint~derived~hasIndex(n) then self~roots(endpoint~byId[endpoint~derived[n][1]]~computed, hard); end
  end
  return hard

/* one kind of gap or conflict: its regions into the findings */
::method report private
  expose endpoint broken maybe
  use strict arg o, cells, list, state, clash, most, found, gaps, opened
  regions = .RulesWalk~merge(list); n = 0
  do b over regions
    n = n + 1; d = b[1]
    if n > most then do; f = .RulesEndpoint~finding("NOTE", "MORE", "", o || ":" (regions~items - most) "more like these are not listed"); f["output"] = o; found~append(f); leave; end
    if d["status"] == "GAP" then do
      r = self~region(o, cells, b, state, opened)
      if r~hasIndex("unsure") then do; maybe~append(.array~of(o, "GAP", "no rule may cover", r)); iterate; end
      if endpoint~otherwise~hasIndex(o) then r["otherwise"] = .RulesSay~value(endpoint~output[o], endpoint~otherwise[o])
      gaps~append(r)
    end
    else do
      r = self~region(o, cells, b, clash, opened); if r~hasIndex("unsure") then do; maybe~append(.array~of(o, d["status"], "the rules may not agree", r)); iterate; end; broken = .true; code = "CONFLICT"; if d["status"] == "FAILED" then code = "RULE_CAN_FAIL"
      f = .RulesEndpoint~finding("ERROR", code, d["winners"]~makeString("L", ", "), o || ":" d["note"] || self~said(d) || ", when" r["when"]); f["output"] = o; f["region"] = r
      found~append(f)
    end
  end

/* Gaps without walking every field at once: all requests are silent until a
   rule speaks. Each rule in turn cuts out what it covers, and only its own
   fields are opened for it. Answers the silent boxes, the steps, whether it
   had to stop, and the sampled fields that were opened. */
::method silent private
  expose endpoint judge
  use strict arg o, cells, asOf, limit
  n = cells~names~items; all = .array~new; steps = 0; rough = .array~new; hush = .directory~new; hush["status"] = "GAP"; hush["opinions"] = .array~new; hush["winners"] = .array~new; hush["note"] = ""; hush["value"] = .nil
  do i = 1 to n; a = .array~new; do k = 1 to cells~parts[i]~items; a~append(k); end; all[i] = a; end
  boxes = .array~of(all)
  do u over endpoint~rules while boxes~items > 0
    if \u~gives~hasItem(o) then iterate
    dated = .false; do x over judge~needs(u); if x~from \== "" | x~until \== "" then dated = .true; end
    dims = .array~new
    do i = 1 to n; if cells~names[i] == cells~asOfName then do; if dated then dims~append(i); end; else if judge~fieldsOf(u)~hasItem(cells~names[i]) then dims~append(i); end
    do i over dims; if cells~rough[i] & \rough~hasItem(cells~names[i]) then rough~append(cells~names[i]); end
    known = .directory~new; next = .array~new; shapes = .directory~new
    do b over boxes
      size = 1; do i over dims; size = size * b[i]~items; end
      judge~spent = judge~spent + size % 8; if judge~tired then return .array~of(.array~new, steps, .true, rough)
      steps = steps + 1 + size % 10; if steps > limit | next~items > 4000 then return .array~of(.array~new, steps, .true, rough)
      /* most boxes are alike in the few fields of this rule: what is left of one is left of all */
      shape = ""; do i over dims; shape = shape || "|" || b[i]~makeString("L", " "); end
      if shapes~hasIndex(shape) then do
        left_ = shapes[shape]; if left_ == .nil then next~append(b)
        else do q over left_; c = b~copy; do i = 1 to dims~items; c[dims[i]] = q[2][i]; end; next~append(c); end
        iterate
      end
      quiet = .array~new; at = .array~new; do i = 1 to dims~items; at[i] = 1; end
      do size
        key = ""; do i = 1 to dims~items; key = key b[dims[i]][at[i]]; end
        if \known~hasIndex(key) then do
          judge~spent = judge~spent + 3; if judge~tired then return .array~of(.array~new, steps, .true, rough)
          f = .directory~new; day = asOf; steps = steps + 1
          do i = 1 to dims~items; v = cells~parts[dims[i]][b[dims[i]][at[i]]]~value; if cells~names[dims[i]] == cells~asOfName then day = v; else f[cells~names[dims[i]]] = v; end
          judge~request(f, day); speaks = .false
          if judge~standing(u)[1] == "SELECTED" then do; r = judge~result(u); speaks = .true; if r~status == "OK" then if u~says(r, o) == .nil then speaks = .false; end
          known[key] = speaks
        end
        if \known[key] then do; c = .array~new; do i = 1 to dims~items; c[i] = .array~of(b[dims[i]][at[i]]); end; quiet~append(.array~of(hush, c, .nil, "")); end
        do i = dims~items to 1 by -1; at[i] = at[i] + 1; if at[i] <= b[dims[i]]~items then leave; at[i] = 1; end
      end
      if quiet~items = size then do; shapes[shape] = .nil; next~append(b); iterate; end
      left_ = quiet; if quiet~items > 0 then left_ = .RulesWalk~merge(quiet); shapes[shape] = left_
      do q over left_; c = b~copy; do i = 1 to dims~items; c[dims[i]] = q[2][i]; end; next~append(c); end
    end
    boxes = next
  end
  out = .array~new
  do b over boxes
    if cells~tied then if \cells~possible(b) then iterate
    day = asOf; do i = 1 to n; if cells~names[i] == cells~asOfName then day = cells~parts[i][b[i][1]]~value; end
    out~append(.array~of(hush, b, .directory~new, day))
  end
  return .array~of(out, steps, .false, rough)

/* Conflicts without walking every field at once. Each rule alone shows where
   it fails; for ANY and UNIQUE two rules at a time show where they disagree.
   .nil when that would not be the whole truth: mandatory rules or priorities
   decide who is heard, or a sum has a limit. Else an array: the cells and
   boxes of each fault, the steps, and whether it had to stop. */
::method apart private
  expose endpoint judge
  use strict arg o, asOf, hard, soft, limit
  how = endpoint~combine[o]; f = endpoint~output[o]; givers = .array~new; must = .false
  do u over endpoint~rules; if u~gives~hasItem(o) then do; givers~append(u); if u~mandatory then must = .true; end; end
  if how == "PRIORITY" | how == "LATEST" then return .nil
  if wordpos(how, "ANY UNIQUE") > 0 & must then return .nil
  if how == "SUM" then if f~min \== "" | f~max \== "" | f~values \== .nil | f~whole then return .nil
  sets = .array~new; do u over givers; sets~append(.array~of(u)); end
  if wordpos(how, "ANY UNIQUE") > 0 then do i = 1 to givers~items; do j = i + 1 to givers~items; sets~append(.array~of(givers[i], givers[j])); end; end
  out = .array~new; steps = 0; cut = .false
  do s over sets
    judge~spent = judge~spent + 4; if steps > 3 * limit | judge~tired then do; cut = .true; leave; end
    uses = .array~new; do u over s; do x over judge~needs(u); if \uses~hasItem(x) then uses~append(x); end; end
    c = .RulesCells~new(endpoint, self~ordered(uses), uses, asOf, hard, soft)
    w = .RulesWalk~new(judge, o, c, .directory~new, asOf, limit, .nil, s); steps = steps + w~steps; if w~stopped | w~rough~items > 0 then cut = .true
    kinds = .directory~new
    do b over w~boxes
      if b[1]["status"] \== "CONFLICT" & b[1]["status"] \== "FAILED" then iterate
      if s~items = 2 & b[1]["winners"]~items < 2 then iterate     /* one that fails alone is reported already */
      k = b[1]["note"] || self~said(b[1]); if \kinds~hasIndex(k) then kinds[k] = .array~new; kinds[k]~append(b)
    end
    do k over kinds~allIndexes~sort; out~append(.array~of(c, kinds[k], w~rough)); end
  end
  return .array~of(out, steps, cut)

/* the facts under these names: a derived name stands for what its rule reads */
::method roots private
  expose endpoint judge
  use strict arg names, into
  do n over names
    if endpoint~derived~hasIndex(n) then do; h = endpoint~byId[endpoint~derived[n][1]]; if h~computed~items = 0 then iterate; do f over judge~fieldsOf(h); if \into~hasItem(f) then into~append(f); end; end
    else if \into~hasItem(n) then into~append(n)
  end

/* the facts these rules use, the most used first: it settles cases sooner */
::method ordered
  expose endpoint judge
  use strict arg uses
  n = .directory~new
  do u over uses; do f over judge~fieldsOf(u); if n~hasIndex(f) then n[f] = n[f] + 1; else n[f] = 1; if u~scope~hasIndex(f) then n[f] = n[f] + 1; end; end
  a = .array~new; do f over n~allIndexes; a~append((9999 - n[f])~right(4, 0) f); end
  out = .array~new; do x over a~sort; out~append(x~subword(2)); end
  return out

::method proof private
  use strict arg state, why, steps
  d = .directory~new; d["proof"] = state; d["conflicts"] = state; d["why"] = why; d["steps"] = .RulesSay~num(steps); d["cases"] = .RulesSay~num(0)
  return d

::method said private
  use strict arg d
  if d["opinions"]~items = 0 then return ""
  a = .array~new; do x over d["opinions"]; if d["winners"]~hasItem(x[1]~id) then a~append(x[1]~id "says" x[2]~string); end
  return " (" || a~makeString("L", "; ") || ")"

::method whole private
  use strict arg o
  r = .directory~new; r["output"] = o; r["when"] = "always"; r["where"] = .directory~new; r["example"] = .directory~new; r["sampled"] = .RulesSay~bool(.false); r["asOf"] = ""
  return r

/* the same for others that walk cells: RulesImpact */
::method regionOf
  forward message "REGION"

/* a box in words: each field that matters and its range, and one request in it */
::method region private
  expose endpoint makers
  use strict arg o, cells, b, state, opened
  r = .directory~new; r["output"] = o; r["sampled"] = .RulesSay~bool(state \== "PROVED"); w = .directory~new; a = .array~new
  do i = 1 to cells~names~items
    if opened~hasItem(cells~names[i]) then do                /* samples prove nothing between them */
      v = .array~new; do k over b[2][i]; v~append(.RulesField~pretty(cells~types[i], cells~parts[i][k]~value)); end
      if cells~types[i] == "RELATION" then t = "no rows"; else do; t = v~section(1, 8)~makeString("L", ", "); if v~items > 8 then t = t "and" (v~items - 8) "more"; end
      w[cells~names[i]] = "tried:" t; a~append(cells~names[i] "at the values tried (" || t || ")"); iterate
    end
    t = cells~describe(i, b[2][i]); if t == "" then iterate
    w[cells~names[i]] = t; f = endpoint~fields[cells~names[i]]; if f \== .nil then if f~partOf \== "" & \f~counts then do; a~append(.RulesField~hasItem(f~partOf, endpoint~fields[f~partOf]~type, f~item, t == "true")); iterate; end
    a~append(cells~names[i] self~words(t))
  end
  r["where"] = w; r["when"] = a~makeString("L", " and "); if a~items = 0 then r["when"] = "always"
  /* the request must be complete, so that sending it shows the same thing */
  e = .directory~new
  do i = 1 to cells~names~items
    n = cells~names[i]; if n == cells~asOfName then iterate
    if b[3]~hasIndex(n) then v = b[3][n]; else v = cells~parts[i][b[2][i][1]]~value
    e[n] = v
  end
  if cells~ties~items > 0 then cells~agree(b[2], e)
  do l over endpoint~sums~allIndexes~sort                      /* rows that show it, or none were found */
    g = cells~goals(b[2], l); if g~items = 0 then iterate; if \makers~hasIndex(l) then makers[l] = .RulesRowMaker~new(endpoint~fields[l], endpoint~sums[l])
    rows = makers[l]~make(g); if rows == .nil then do; r["unsure"] = l; rows = makers[l]~last; end; do n over g~allIndexes; e~remove(n); end; e[l] = rows
  end
  do n over e~allIndexes; e[n] = .RulesSay~value(endpoint~fields[n], e[n]); end
  if endpoint~parts~items > 0 then e = endpoint~gathered(e)
  r["example"] = e; r["asOf"] = .RulesField~pretty("DATE", b[4])
  return r

::method words private
  use strict arg t
  if pos(t~left(1), "<>") > 0 | t~left(4) == "not(" then return t
  if t~left(1) == "[" | t~left(1) == "(" then return "in" t
  if t~pos(",") > 0 then return "one of" t
  return "=" t

::method finish private
  expose endpoint
  use strict arg out, found, gaps, proofs
  bad = .false; do f over found; if f["severity"] == "ERROR" then bad = .true; end
  open = .false; do g over gaps; if \g~hasIndex("otherwise") then open = .true; end
  if bad then out["status"] = "INCOMPATIBLE"; else if open then out["status"] = "COMPATIBLE_WITH_GAPS"; else out["status"] = "COMPATIBLE"
  out["findings"] = found; out["gaps"] = gaps; out["proof"] = proofs
  return out
