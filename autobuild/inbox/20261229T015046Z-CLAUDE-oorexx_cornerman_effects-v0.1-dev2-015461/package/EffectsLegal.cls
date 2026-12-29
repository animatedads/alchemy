/* EffectsLegal.cls -- what the caller's own rules and contracts say to an action. Model: Legal Effect v0.14, by ChatGPT, not changed.
 *  The package holds no law. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. */
::options digits 20
::requires "EffectsForm.cls"
::requires "EffectsWords.cls"
::requires "LegalEffect.cls"
::requires "RulesSay.cls"
::class EffectsLegal public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-28"
::constant advice "These are the rules that you sent, applied as you wrote them. Whether they are right, complete or in force is not checked. This is no legal advice."
::constant bound "CONTRACT TREATY LICENCE ADMINISTRATIVE_ORDER COLLECTIVE_AGREEMENT"
/* a rule without a territory holds in the whole of its authority. For the model it would hold nowhere but where the caller also said "*". No code of a caller has a space */
::constant whole "ALL OF IT"
::method model class
  return .LegalEffectBuild~API_VERSION
::method ask class
  use strict arg f, g, now
  if \f~names(g, "", "action facts changes on place sources rules prevails") then return .nil
  W = .EffectsWords; action = f~code(g, "", "action", "X", .true)~upper; day = f~day(g, "", "on", now~left(10)); kinds = .directory~new; used = .directory~new
  facts = .LegalFactSet~new; x = self~facts(f, g, "facts", facts, .nil, kinds); act = .LegalAction~new(action); x = self~facts(f, g, "changes", .nil, act, kinds); ctx = .LegalContext~new("Q", day, day, facts)
  here = .directory~new; vague = .directory~new; p = g["place"]; if p \== .nil then do; if p~isA(.Array) then list = f~list(g, "", "place", 20); else do; list = .array~of(p); end; do i = 1 to list~items; at = "place["i"]"; if \f~names(list[i], at, "authority territory") then iterate; a = f~code(list[i], at, "authority", "", .true)~upper; if a == "" then iterate; b = f~code(list[i], at, "territory")~upper; x = ctx~addJurisdiction(.LegalJurisdictionClaim~new(a, self~whole)); here[a] = .true; if b == "" then vague[a] = .true; else x = ctx~addJurisdiction(.LegalJurisdictionClaim~new(a, b)); end; end
  gen = .LegalRuleGeneration~new("Q", "1"); src = .directory~new; list = f~list(g, "", "sources", 50, .true)
  do i = 1 to list~items
    e = list[i]; at = "sources["i"]"; if \f~names(e, at, "id kind title applies") then iterate; id = f~code(e, at, "id", "", .true)~upper; x = f~fresh(src, id, at".id"); k = f~word(e, at, "kind", W~list("sourceKind"), "POLICY", .true); t = f~text(e, at, "title", 200, id); if id == "" then iterate
    src[id] = t; b = f~flag(e, at, "applies"); if wordpos(k, self~bound) > 0 then do; if b == "" then x = f~bad(at".applies", "is needed for a" k": true when it is in force between the parties here, else false"); if b == 1 then x = ctx~bindSource(id); end; else if b \== "" then x = f~bad(at".applies", "is only for" self~bound)
    x = gen~addSource(.NormativeSource~new(id, k, t))
  end
  list = f~list(g, "", "rules", 60, .true); seen = .directory~new; about = 0; norms = .directory~new; asked = .directory~new; raw = .directory~new
  do i = 1 to list~items
    e = list[i]; at = "rules["i"]"; if \f~names(e, at, "id source clause about effect reason when unless from until place settles") then iterate
    id = f~code(e, at, "id", "", .true); x = f~fresh(seen, id, at".id"); if id == "" then id = "r"i; s = f~code(e, at, "source", "", .true)~upper; if s \== "" then if \src~hasIndex(s) then x = f~bad(at".source", "is not in sources:" s)
    about_ = f~code(e, at, "about", "", .true)~upper; eff = f~word(e, at, "effect", W~list("effect"), "REVIEW", .true); from = f~day(e, at, "from"); until_ = f~day(e, at, "until"); if from \== "" & until_ \== "" then if until_ << from then x = f~bad(at".until", "lies before from")
    n = .LegalNorm~new(id, s, f~text(e, at, "clause", 60, "-"), "RULE", about_, eff, "*", f~text(e, at, "reason", 300), .LegalTemporalScope~new("", from, until_), "*", f~code(e, at, "settles")~upper); if about_ == action then about += 1
    y = e["place"]; if y \== .nil then if f~names(y, at".place", "authority territory") then do; a = f~code(y, at".place", "authority", "", .true)~upper; b = f~code(y, at".place", "territory")~upper
      if a \== "" then do; if about_ == action then if here~items = 0 then x = f~bad("place", "is needed:" at "is only for" a); else if b \== "" & vague~hasIndex(a) then x = f~bad("place", "needs a territory in" a":" at "is only for" b". ELSEWHERE will do when it is none of those in the rules"); if b == "" then b = self~whole; x = n~addJurisdiction(.LegalJurisdictionClaim~new(a, b)); end; end
    do side over .array~of("when", "unless"); l2 = f~list(e, at, side, 30); do j = 1 to l2~items; y = l2[j]; a2 = at"."side"["j"]"; q = self~test(f, y, a2, kinds, asked, about_ == action); if q \== .nil then if side == "when" then x = n~addCondition(q); else x = n~addException(q); end; end
    norms[id~upper] = n; raw[id~upper] = id
  end
  do k over norms~allIndexes~sort; x = gen~addNorm(norms[k]); end
  list = f~list(g, "", "prevails", 50)
  do i = 1 to list~items; e = list[i]; at = "prevails["i"]"; if \f~names(e, at, "source over by") then iterate; a = f~code(e, at, "source", "", .true)~upper; b = f~code(e, at, "over", "", .true)~upper; c = f~code(e, at, "by", a)~upper; do t over .array~of(a, b, c); if t \== "" then if \src~hasIndex(t) then x = f~bad(at, "names a source that is not in sources:" t); end; if a == b & a \== "" then x = f~bad(at, "a source cannot prevail over itself"); x = gen~addAuthorityRule(.LegalAuthorityRule~new("p"i, c, "-", a, b)); end
  if \f~ok then return .nil
  x = gen~seal; r = .LegalEffectEngine~new~evaluate(act, gen, ctx); if \r~ok then return f~bad("rules", "the model refused it:" r~code r~detail)
  v = r~value; d = .directory~new; d["modelStatus"] = v~status; d["status"] = self~stricter(v~status, v~dispositions); if about = 0 then d["status"] = "NO_RULE"
  if d["status"] \== d["modelStatus"] then if about = 0 then d["changedBecause"] = "The model calls an action without any rule ADMISSIBLE."; else d["changedBecause"] = "The answer of the model depended on the order of the rules. The stricter one is given."
  now_ = .directory~new; do m over v~newlyApplicable; now_[m~norm~normId] = .true; end; off = .directory~new; do m over v~suppressedMatches; off[m~norm~normId] = .true; end
  a = .array~new; duties = .array~new
  do m over v~afterMatches
    n = m~norm; q = .directory~new; q["id"] = raw[n~normId]; q["source"] = src[n~sourceId]; if n~provisionId \== "-" then q["clause"] = n~provisionId; q["effect"] = n~disposition; q["result"] = m~status; if off~hasIndex(n~normId) then q["result"] = "OVERRULED"; if n~rationale \== "" then q["reason"] = n~rationale
    w_ = .array~new; do t over m~reasons; w_~append(t); end; q["because"] = w_; q["broughtInByTheAction"] = .RulesSay~bool(now_~hasIndex(n~normId)); a~append(q); if q["result"] == "APPLIES" & n~disposition == "REQUIRES_OBLIGATION" then duties~append(q["id"])
  end
  d["rules"] = self~byId(a); d["duties"] = self~sorted(duties); k = .array~new; do c over v~unresolvedConflicts; k~append(self~sorted(.array~of(raw[c~leftMatch~norm~normId], raw[c~rightMatch~norm~normId]))~makeString("L", " and ")); end; d["contradict"] = self~sorted(k); d["on"] = day
  /* what each side of a missing fact would give, one fact at a time */
  open_ = .directory~new; do m over v~afterMatches; if m~status == "UNRESOLVED" then do t over m~predicateEvaluations; if t~result == "UNKNOWN" then open_[t~predicate~factName] = .true; end; end
  miss = .array~new; room = min(10, 30 % max(1, about))
  do n over asked~allIndexes~sort
    if \open_~hasIndex(n) then iterate; q = .directory~new; q["fact"] = asked[n][1]
    if asked[n][2] == "BOOLEAN" & room > 0 then do; q["ifFalse"] = self~side(act, gen, ctx, n, .false); q["ifTrue"] = self~side(act, gen, ctx, n, .true); room = room - 1; end
    else if asked[n][2] == "BOOLEAN" then q["note"] = "what each side would give was not worked out: too many rules or missing facts for one question"
    miss~append(q)
  end
  un = .directory~new; do n over .array~of("facts", "changes"); o = g[n]; if o \== .nil then do k over o~allIndexes; if \kinds~hasIndex("?" k~upper) then un[k~string] = .true; end; end; d["factsNotUsed"] = un~allIndexes~sort
  d["missingFacts"] = miss; d["advice"] = self~advice; return d
/* the status when one fact is known. The model has its own comparison for this; it gives the same status and takes many times as long */
::method side class private
  use strict arg act, gen, ctx, n, value
  c = ctx~clone; x = c~facts~putKnown(n, value); v = .LegalEffectEngine~new~evaluate(act, gen, c)~value; return self~stricter(v~status, v~dispositions)
/* the model takes the first of a duty and a review that it meets, so the order of the rules decided. The stricter one holds */
::method stricter class private
  use strict arg s, disp
  if s == "CONDITIONAL" then do t over disp; if t == "REVIEW" | t == "STATUS_EFFECT" then return "REVIEW_REQUIRED"; end; return s
::method sorted class private
  use strict arg a
  b = .array~new; do t over a; b~append(t); end; return b~sort
::method byId class private
  use strict arg a
  k = .directory~new; do q over a; k[q["id"]] = q; end; b = .array~new; do n over k~allIndexes~sort; b~append(k[n]); end; return b
/* facts: true, false, a number, a code, or null for "not known". kinds holds what each name is, so that no rule compares a yes with a number */
::method facts class private
  use strict arg f, g, name, set, act, kinds
  o = g[name]; if o == .nil then return .false; if \o~isA(.Directory) then return f~bad(name, "must be an object { }"); if o~items > 200 then return f~bad(name, "must have at most 200 entries"); twice = .directory~new
  do k over o~allIndexes~sort
    at = name"."k~left(min(40, k~length)); c = f~codeOf(k, at); if c == "" then iterate; n = c~upper; if twice~hasIndex(n) then do; x = f~bad(at, "is there twice; capital letters make no difference"); iterate; end; twice[n] = .true
    v = o[k]; if v == .nil then do; if act \== .nil then x = f~bad(at, "an action cannot change a fact to null"); else x = set~putUnknown(n); iterate; end
    w = self~valued(f, v, at); if w == .nil then iterate; if kinds~hasIndex(n) then if kinds[n] \== w[1] then x = f~bad(at, "is" w[1] "here and" kinds[n] "elsewhere"); kinds[n] = w[1]; if act == .nil then x = set~putKnown(n, w[2]); else x = act~setFact(n, w[2])
  end
  return .true
::method valued class private
  use strict arg f, v, at
  if v~isA(.JSONBoolean) then return .array~of("BOOLEAN", v~string == 1)
  if .EffectsForm~isNumber(v) then return .array~of("NUMBER", v / 1)
  c = f~codeOf(v, at); if c == "" then return .nil; return .array~of("CODE", c)
::method test class private
  use strict arg f, y, at, kinds, asked, counts
  if \f~names(y, at, "fact is isNot known") then return .nil
  n = f~code(y, at, "fact", "", .true); if n == "" then return .nil; k = 0; do t over .array~of("is", "isNot", "known"); if y[t] \== .nil then do; k += 1; how = t; end; end; if k \= 1 then return f~bad(at, "needs exactly one of these", "is isNot known")
  u = n~upper; if counts then kinds["?" u] = .true
  if how == "known" then do; b = f~flag(y, at, "known"); if b == "" then return .nil; if b then do; if counts & \asked~hasIndex(u) then asked[u] = .array~of(n, "ANY"); return .LegalPredicate~new(n, "PRESENT"); end; return .LegalPredicate~new(n, "UNKNOWN"); end
  w = self~valued(f, y[how], at"."how); if w == .nil then return .nil
  if kinds~hasIndex(u) then if kinds[u] \== w[1] then return f~bad(at"."how, "is" w[1]", and" n "is" kinds[u] "elsewhere"); kinds[u] = w[1]; if counts then asked[u] = .array~of(n, w[1])
  if w[1] == "BOOLEAN" then do; b = w[2]; if how == "isNot" then b = \b; if b then return .LegalPredicate~new(n, "KNOWN_TRUE"); return .LegalPredicate~new(n, "KNOWN_FALSE"); end
  if how == "is" then return .LegalPredicate~new(n, "EQUALS", w[2]); return .LegalPredicate~new(n, "NOT_EQUALS", w[2])
