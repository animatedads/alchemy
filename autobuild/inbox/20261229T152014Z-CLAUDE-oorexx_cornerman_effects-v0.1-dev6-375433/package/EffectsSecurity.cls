/* EffectsSecurity.cls -- what may be done now, action by action, with what the caller found out. Model: Security Effect v0.15: by ChatGPT, corrected by Claude.
 *  It does not ask who somebody is, gives no score and keeps nothing. EF14 to EF22. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::options digits 20
::requires "EffectsForm.cls"
::requires "EffectsWords.cls"
::requires "SecurityEffectV015.cls"
::requires "RulesSay.cls"
::class EffectsSecurity public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-29"
::constant note "These are the rules that you sent, applied to one action at a time. This says nothing about the person. Somebody who is held back must be able to reach a human."
/* from weak to strict */
::constant ranks "ALLOW CAUTION NO_RULE REVIEW_REQUIRED HOLD REJECT"
::constant compares "is isNot atLeast atMost moreThan lessThan"
::method model class
  return .SecurityEffectBuild~API_VERSION
::method rank class private
  use strict arg s
  return wordpos(s, self~ranks)
::method ask class
  use strict arg f, g, now
  if \f~names(g, "", "at actions findings rules") then return .nil
  at_ = f~moment(g, "", "at", now); day = at_~isoDate~left(10); kinds = .directory~new; acts = .array~new; seen = .directory~new; list = f~list(g, "", "actions", 20, .true)
  do i = 1 to list~items
    e = list[i]; at = "actions["i"]"; if \f~names(e, at, "id does details") then iterate; a = .directory~new; a["id"] = f~code(e, at, "id", "a"i); x = f~fresh(seen, a["id"], at".id"); a["does"] = f~code(e, at, "does", "", .true)~upper; a["details"] = self~details(f, e, at, kinds); acts~append(a)
  end
  found = .array~new; seen = .directory~new; list = f~list(g, "", "findings", 100); late = .array~new; have = .directory~new
  do i = 1 to list~items
    e = list[i]; at = "findings["i"]"; if \f~names(e, at, "id what state confidence from until source") then iterate; q = .directory~new; q["id"] = f~code(e, at, "id", "f"i); x = f~fresh(seen, q["id"], at".id"); q["what"] = f~code(e, at, "what", "", .true)~upper; q["state"] = f~word(e, at, "state", .EffectsWords~list("known"), "CONCERN", .true)
    q["confidence"] = f~number(e, at, "confidence", 0, 100); x = f~code(e, at, "source"); from = f~moment(e, at, "from"); until_ = f~moment(e, at, "until"); if from \== .nil & until_ \== .nil then if until_ < from then x = f~bad(at".until", "lies before from")
    have[q["what"]] = .true; good = .true; if from \== .nil then if from > at_ then good = .false; if until_ \== .nil then if until_ < at_ then good = .false; if good then found~append(q); else late~append(q["id"])
  end
  rules = .array~new; seen = .directory~new; list = f~list(g, "", "rules", 60, .true)
  do i = 1 to list~items
    e = list[i]; at = "rules["i"]"; if \f~names(e, at, "id about then findings unless details require reason from until") then iterate; r = .directory~new; r["id"] = f~code(e, at, "id", "", .true); x = f~fresh(seen, r["id"], at".id"); r["about"] = f~code(e, at, "about")~upper; r["then"] = f~word(e, at, "then", .EffectsWords~list("then"), "HOLD", .true)
    r["reason"] = f~text(e, at, "reason", 300); r["require"] = f~codes(e, at, "require", 10); r["findings"] = self~wanted(f, e, at, "findings"); r["unless"] = self~wanted(f, e, at, "unless"); r["details"] = self~compared(f, e, at, kinds)
    from = f~day(e, at, "from"); until_ = f~day(e, at, "until"); if from \== "" & until_ \== "" then if until_ << from then x = f~bad(at".until", "lies before from"); r["on"] = .true; if from \== "" then if day << from then r["on"] = .false; if until_ \== "" then if day >> until_ then r["on"] = .false; rules~append(r)
  end
  if \f~ok then return .nil
  /* by id, so that the order in which things come changes nothing */
  rules = self~byId(rules); found = self~byId(found); d = .directory~new; kind = .directory~new; do q over found; if \kind~hasIndex(q["what"]) then kind[q["what"]] = .array~new; kind[q["what"]]~append(q); end; plans = .directory~new; do r over rules; if r["on"] then x = self~prepare(r, kind); end; out = .array~new; worst = ""; first = ""
  snap = .SecuritySnapshot~new("Q", "Q", at_); do q over found; c = q["confidence"]; if c == "" then c = 0; x = snap~addFinding(.SecurityFinding~new(q["id"], q["what"], q["state"], "Q", c, at_)~seal); end; x = snap~seal
  do a over acts; o = self~one(a, kind, rules, at_, snap, plans); if o == .nil then return f~bad("rules", "the model refused it"); out~append(o); if worst == "" then do; worst = o["status"]; first = o["id"]; end; else if self~rank(o["status"]) > self~rank(worst) then do; worst = o["status"]; first = o["id"]; end; else if o["status"] == worst & o["id"]~upper << first~upper then first = o["id"]; end
  d["status"] = worst; d["strictest"] = first; d["actions"] = out; d["at"] = at_~isoDate~left(19)"Z"; d["note"] = self~note; d["findingsOutOfTime"] = self~sorted(late)
  /* what met nothing: a misspelt name shows here */
  want = .directory~new; does = .directory~new; do a over acts; does[a["does"]] = .true; end; names = .directory~new
  do r over rules; if \r["on"] then iterate; if r["about"] \== "" & \does~hasIndex(r["about"]) then iterate; do l over .array~of(r["findings"], r["unless"]); do w over l; want[w["what"]] = .true; end; end; do w over r["details"]; names[w["name"]] = .true; end; end
  un = .array~new; do q over found; if \want~hasIndex(q["what"]) then un~append(q["id"]); end; d["findingsNotUsed"] = self~sorted(un); no = .array~new; do n over want~allIndexes; if \have~hasIndex(n) then no~append(n); end; d["findingsNotGiven"] = no~sort
  un = .directory~new; do a over acts; do n over a["details"]~allIndexes; if \names~hasIndex(n) then un[n] = .true; end; end; d["detailsNotUsed"] = un~allIndexes~sort; return d
/* one action. The rules that are settled go to the model, and it decides. Those that lack something are looked at beside it */
::method one class private
  use strict arg a, kind, rules, at_, snap, plans
  act = .SecurityActionSurface~new(a["id"], "Q", a["does"], at_); open_ = .array~new; about = 0; mine = .directory~new; applied = .array~new
  do n over a["details"]~allIndexes; if a["details"][n] \== .nil then x = act~putAttribute(n, a["details"][n][2]); end; x = act~seal
  do r over rules
    if \r["on"] then iterate; if r["about"] \== "" & r["about"] \== a["does"] then iterate; about = about + 1; miss = self~missing(r, a); if miss == .nil then iterate; if miss~items > 0 then do; open_~append(.array~of(r, miss)); iterate; end
    mine[r["id"]~upper] = r
  end
  /* the same settled rules, the same policy */
  k = mine~allIndexes~sort~makeString("L", " "); if \plans~hasIndex(k) then do; p = .SecurityPolicyFramework~new("Q", "1", at_, .nil, "CALLER", "CALLER"); do n over mine~allIndexes~sort; x = p~addRule(mine[n]["model"]); end; plans[k] = p~seal; end; p = plans[k]; v = .SecurityEffectEngine~new~evaluate(act, snap, p); if \v~ok then return .nil; v = v~value
  /* two accounts of the same rules. When they differ, no answer is better than one of them */
  if v~appliedRules~items \= mine~items then raise syntax 88.900 array("the model and the door disagree about a rule")
  o = .directory~new; o["id"] = a["id"]; o["does"] = a["does"]; s = v~disposition; o["modelStatus"] = s; need = .directory~new; why = .array~new
  do n over v~appliedRules
    r = mine[n~ruleId]; w = .directory~new; w["rule"] = r["id"]; w["says"] = r["then"]; if r["reason"] \== "" then w["reason"] = r["reason"]; w["findings"] = r["because"]; if r["against"]~items > 0 then w["speaksAgainst"] = r["against"]; why~append(w); do c over r["require"]; need[c] = .true; end
  end
  o["because"] = why; o["require"] = need~allIndexes~sort; more = 0; l = .array~new
  do z over open_; w = .directory~new; w["rule"] = z[1]["id"]; w["wouldSay"] = z[1]["then"]; w["missing"] = z[2]; if z[1]["reason"] \== "" then w["reason"] = z[1]["reason"]; l~append(w); more = max(more, self~rank(z[1]["then"])); end; o["open"] = l
  if about = 0 then do; o["changedBecause"] = "The model calls an action without any rule ALLOW."; s = "NO_RULE"; end
  else do; more = min(more, self~rank("REVIEW_REQUIRED")); if more > self~rank(s) then do; s = self~ranks~word(more); o["changedBecause"] = "A stricter rule could not be settled. See open."; end; end
  o["status"] = s; o["inWords"] = .EffectsWords~means("status", s); return o
/* what a rule lacks to be settled: a list, empty when it is settled and applies, .nil when it does not apply whatever comes.
   The findings are the same for every action and are looked at once, the details for each action */
/* once for each rule: what its findings lack, what they are, and the rule of the model */
::method prepare class private
  use strict arg r, kind
  r["lacks"] = self~lacks(r, kind); if r["lacks"] == .nil then return .false; ids = .directory~new; against = .directory~new
  do w over r["findings"]; if kind~hasIndex(w["what"]) then do q over kind[w["what"]]; if q["state"] == w["state"] then do; c = q["confidence"]; if c == "" then c = 0; if c >= w["atLeast"] then ids[q["id"]] = .true; end; else if q["state"] == "SUPPORT" then against[q["id"]] = .true; end; end; r["because"] = ids~allIndexes~sort; r["against"] = against~allIndexes~sort
  n = .SecurityPolicyRule~new(r["id"], 100, "*", r["then"]); do w over r["findings"]; x = n~requireFinding(w["what"], w["state"], w["atLeast"]); end; do w over r["unless"]; x = n~forbidFinding(w["what"], w["state"], w["atLeast"]); end
  do w over r["details"]; x = n~addCriterion(w["name"], "EQ NE GE LE GT LT"~word(wordpos(w["how"], self~compares)), w["value"][2]); end; do c over r["require"]; x = n~addConstraint(c); end; r["model"] = n~seal; return .true
::method lacks class private
  use strict arg r, kind
  m = .array~new
  do side over .array~of("findings", "unless"); do w over r[side]
    yes = .false; ask = ""
    if kind~hasIndex(w["what"]) then do q over kind[w["what"]]
      if q["state"] == w["state"] then do; if w["atLeast"] = 0 then yes = .true; else if q["confidence"] == "" then ask = "the confidence of" q["id"]; else if q["confidence"] >= w["atLeast"] then yes = .true; end
      else if q["state"] == "UNKNOWN" then if ask == "" then ask = "whether" q["id"] "is so:" w["what"]
    end
    if side == "findings" then do; if yes then iterate; if ask == "" then return .nil; m~append(ask); end; else do; if yes then return .nil; if ask \== "" then m~append(ask); end
  end; end
  return m
::method missing class private
  use strict arg r, a
  if r["lacks"] == .nil then return .nil; m = .array~new; do t over r["lacks"]; m~append(t); end
  do w over r["details"]
    v = a["details"][w["name"]]; if v == .nil then do; m~append("the detail" w["name"]); iterate; end; h = w["how"]; b = w["value"][2]; v = v[2]
    select; when h == "is" then y = v~upper == b~upper; when h == "isNot" then y = v~upper \== b~upper; when h == "atLeast" then y = v >= b; when h == "atMost" then y = v <= b; when h == "moreThan" then y = v > b; otherwise y = v < b; end; if \y then return .nil
  end
  return m~sort
::method wanted class private
  use strict arg f, e, at, name
  out = .array~new; l = f~list(e, at, name, 10); do i = 1 to l~items; a2 = at"."name"["i"]"; if \f~names(l[i], a2, "what state atLeast") then iterate; w = .directory~new; w["what"] = f~code(l[i], a2, "what", "", .true)~upper; w["state"] = f~word(l[i], a2, "state", .EffectsWords~list("known"), "CONCERN", name == "unless"); w["atLeast"] = f~number(l[i], a2, "atLeast", 0, 100, 0); out~append(w); end; return out
/* details of an action: true, false, a number, a code, or null for "not known". A name means one kind of thing in the whole question */
::method details class private
  use strict arg f, e, at, kinds
  d = .directory~new; o = e["details"]; if o == .nil then return d; if \o~isA(.Directory) then do; x = f~bad(at".details", "must be an object { }"); return d; end; if o~items > 50 then do; x = f~bad(at".details", "must have at most 50 entries"); return d; end
  do k over o~allIndexes~sort; a2 = at".details."k~left(min(40, k~length)); c = f~codeOf(k, a2)~upper; if c == "" then iterate; if d~hasIndex(c) then do; x = f~bad(a2, "is there twice; capital letters make no difference"); iterate; end; if o[k] == .nil then iterate; v = self~valued(f, o[k], a2, c, kinds); if v \== .nil then d[c] = v; end; return d
::method compared class private
  use strict arg f, e, at, kinds
  out = .array~new; l = f~list(e, at, "details", 10)
  do i = 1 to l~items; y = l[i]; a2 = at".details["i"]"; if \f~names(y, a2, "name" self~compares) then iterate; w = .directory~new; w["name"] = f~code(y, a2, "name", "", .true)~upper; k = 0; do t over self~compares~makeArray(" "); if y[t] \== .nil then do; k = k + 1; w["how"] = t; end; end; if k \= 1 then do; x = f~bad(a2, "needs exactly one of these", self~compares); iterate; end; if w["name"] == "" then iterate
    w["value"] = self~valued(f, y[w["how"]], a2"."w["how"], w["name"], kinds); if w["value"] == .nil then iterate; if wordpos(w["how"], "is isNot") = 0 & w["value"][1] \== "NUMBER" then do; x = f~bad(a2"."w["how"], "must be a number"); iterate; end; out~append(w); end; return out
::method valued class private
  use strict arg f, v, at, name, kinds
  if v~isA(.JSONBoolean) then w = .array~of("BOOLEAN", v~string); else if .EffectsForm~isNumber(v) then do; if v~length > 19 then return f~bad(at, "must have at most 19 digits"); w = .array~of("NUMBER", v / 1); end; else do; c = f~codeOf(v, at); if c == "" then return .nil; w = .array~of("CODE", c); end
  if kinds~hasIndex(name) then if kinds[name] \== w[1] then return f~bad(at, "is" w[1] "here and" kinds[name] "elsewhere"); kinds[name] = w[1]; return w
::method sorted class private
  use strict arg a
  b = .array~new; do t over a; b~append(t); end; return b~sort
::method byId class private
  use strict arg a
  k = .directory~new; do q over a; k[q["id"]~upper] = q; end; b = .array~new; do n over k~allIndexes~sort; b~append(k[n]); end; return b
