/* CasesDesk.cls -- opens, moves, shows and erases cases in the store of one account. The model decides (Relationship Case v0.2, by ChatGPT).
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::options digits 20
::requires "CasesPolicy.cls"
::requires "EffectsForm.cls"
::requires "RulesSay.cls"
::requires "RelationshipCase.cls"
::requires "crypto.cls"
/* what is there already, as far as the model looks at it */
::class CasesPast
::attribute elementId
::attribute elementType
::attribute semanticKind
::attribute sourceSystem
::attribute sourceRef
::attribute visibilityClass
::attribute eventId
::attribute row
::class CasesDesk public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::constant most 5000
::constant perCase 300
::method init
  expose store now f
  use strict arg store, now
  f = .EffectsForm~new
::method sha class
  use strict arg t
  return .SHA256~new(t)~digest~lower
/* what is read back from the store may be a number object already */
::method num class
  use strict arg v
  return .RulesNumber~new(v~string)
/* answers: a directory with status, or error and detail. decided is 1 when a rule decided */
::method failed class
  use strict arg code, detail
  d = .directory~new; d["error"] = code; d["detail"] = detail; return d
::method invalid private
  expose f
  d = .directory~new; d["status"] = "INVALID"; d["invalid"] = f~wrong; return d
::method unknownCase private
  use strict arg id
  return .CasesDesk~failed("NOT_FOUND", "there is no case" id "for this role")
::method load private
  expose store
  use strict arg key
  t = store~get(key); if t == .nil then return .nil; return .RulesSay~read(t)
/* ---- policies */
::method policy
  expose store
  use strict arg name, version = ""
  h = self~load("H|"name); if h == .nil then return .nil; if version == "" then version = h["current"]~string
  t = store~get("P|"name"|"version); if t == .nil then return .nil; p = .CasesPolicy~read(.EffectsForm~new, .json~new~fromJson(t)); if p == .nil then return .nil; p~version = version; return p
::method release private
  expose store
  use strict arg p
  return .CasesRelease~new(p, .CasesDesk~sha(store~get("P|"p~name"|"p~version)))
::method putPolicy
  expose store now f
  use strict arg g
  if \f~names(g, "", "policy try by") then return self~invalid; by = f~code(g, "", "by", "", .true); try = f~flag(g, "", "try") == 1; if g["policy"] == .nil then x = f~bad("policy", "is needed"); if \f~ok then return self~invalid
  in = .EffectsForm~new; p = .CasesPolicy~read(in, g["policy"]); if p == .nil then do; do w over in~wrong; x = f~bad(strip("policy."w["field"], "T", "."), w["problem"], wordsOf(w)); end; return self~invalid; end
  d = .directory~new; d["policy"] = p~name; bad = p~problems; d["problems"] = bad; if bad~items > 0 then do; d["status"] = "NOT_PUBLISHED"; return d; end
  t = p~text; h = self~load("H|"p~name); if h == .nil then do; h = .directory~new; h["versions"] = .array~new; h["current"] = 0; end
  else if store~get("P|"p~name"|"h["current"]~string) == t then do; d["status"] = "UNCHANGED"; d["version"] = .CasesDesk~num(h["current"]); return d; end
  if try then do; d["status"] = "FIT"; return d; end; n = h["current"]~string + 1; if n > 999 then return .CasesDesk~failed("INVALID_ARGUMENT", "a policy has at most 999 versions")
  if store~get("L") == .nil then names = ""; else names = store~get("L"); if wordpos(p~name, names) = 0 then do; if names~words >= 50 then return .CasesDesk~failed("INVALID_ARGUMENT", "an account has at most 50 policies"); names = strip(names p~name); end
  q = .directory~new; q["version"] = .CasesDesk~num(n); q["at"] = now; q["by"] = by; q["sha256"] = .CasesDesk~sha(t); list = .array~new; do v over h["versions"]; v["version"] = .CasesDesk~num(v["version"]); list~append(v); end; list~append(q); h["versions"] = list; h["current"] = .CasesDesk~num(n); h["title"] = p~title
  if \store~put("P|"p~name"|"n, t) | \store~put("H|"p~name, .RulesSay~json(h)) | \store~put("L", names) then return .CasesDesk~failed("INTERNAL", "the policy could not be stored"); d["status"] = "PUBLISHED"; d["version"] = .CasesDesk~num(n); return d
wordsOf: procedure; use arg w; if w~hasIndex("use") then return w["use"]~makeString("L", " "); return ""
::method policies
  expose store f
  use strict arg g
  if \f~names(g, "", "policy version") then return self~invalid; n = f~code(g, "", "policy")~upper; v = f~number(g, "", "version", 1, 999, "", .true); if \f~ok then return self~invalid; d = .directory~new; d["status"] = "DONE"
  if n == "" then do; a = .array~new; t = store~get("L"); if t == .nil then t = ""; do n over t~makeArray(" ")~sort; h = self~load("H|"n); q = .directory~new; q["policy"] = n; q["title"] = h["title"]; q["current"] = .CasesDesk~num(h["current"]); a~append(q); end; d["policies"] = a; return d; end
  h = self~load("H|"n); if h == .nil then return .CasesDesk~failed("NOT_FOUND", "there is no policy" n); if v == "" then v = h["current"]~string; t = store~get("P|"n"|"v); if t == .nil then return .CasesDesk~failed("NOT_FOUND", "policy" n "has no version" v)
  d["policy"] = n; d["version"] = .CasesDesk~num(v); d["current"] = .CasesDesk~num(h["current"]); d["text"] = self~numbers(.json~new~fromJson(t)); l = .array~new; do q over h["versions"]; q["version"] = .CasesDesk~num(q["version"]); l~append(q); end; d["versions"] = l; return d
/* true and false as the JSON writer wants them */
::method numbers private
  use strict arg v
  if v~isA(.JSONBoolean) then return .RulesSay~bool(v~string == 1)
  if v~isA(.Array) then do; a = .array~new; do z over v; a~append(self~numbers(z)); end; return a; end
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = self~numbers(v[k]); end; return d; end; return v~string
/* ---- a case in the store, and as an object of the model */
::method key private
  use strict arg id
  return "C|"id~upper
::method object private
  use strict arg c
  o = .RelationshipCase~new(c["id"], c["kind"], c["state"], .EffectsForm~momentOf(c["opened"]), c["priority"], c["secrecy"], c["owner"], c["ownerRole"]); t = .table~new
  do k over .array~of("caseId id", "caseType kind", "state state", "priority priority", "visibilityClass secrecy", "ownerId owner", "ownerRole ownerRole", "revision revision"); t[k~word(1)] = c[k~word(2)]~string; end
  t["openedAt"] = o~openedAt~string; t["updatedAt"] = .EffectsForm~momentOf(c["updated"])~string; e = .array~new; do r over c["attached"]; e~append(self~past(r)); end; t["elements"] = e; h = .array~new; do i = 1 to c["history"]~items; q = .CasesPast~new; q~eventId = i; h~append(q); end; t["events"] = h; x = o~queueRestoreState(t); return o
::method past private
  use strict arg r
  q = .CasesPast~new; q~elementId = r["id"]; q~elementType = r["what"]; q~semanticKind = r["sort"]; q~sourceSystem = r["system"]; q~sourceRef = r["ref"]; q~visibilityClass = r["secrecy"]; q~row = r; return q
/* what this role sees of the case, by the newest version of the policy: .nil for nothing */
::method seen private
  use strict arg c, role
  p = self~policy(c["policy"]); r = .RelationshipCaseEngine~new(self~release(p))~project(self~object(c), role, .DateTime~new); if \r~ok then return .nil; return r~value
/* the case that a role may work on, or the answer */
::method mine private
  expose f
  use strict arg g
  id = f~code(g, "", "case", "", .true); role = f~code(g, "", "role", "", .true)~upper; if \f~ok then return self~invalid
  c = self~load(self~key(id)); if c == .nil then return self~unknownCase(id); if c~hasIndex("erased") then return self~unknownCase(id); v = self~seen(c, role); if v == .nil then return self~unknownCase(id); c["view"] = v; return c
::method shell private
  use strict arg c
  d = .directory~new; d["status"] = "RESTRICTED"; d["case"] = c["id"]; d["inWords"] = "There is such a case. This role may know no more, and cannot act on it."; return d
/* ---- questions */
::method get
  expose f
  use strict arg g
  if \f~names(g, "", "case role") then return self~invalid; c = self~mine(g); if \c~hasIndex("view") then return c; if c["view"]~shellOnly then return self~shell(c)
  d = self~brief(c); d["status"] = "DONE"; a = .array~new; shown = .directory~new; do e over c["view"]~elements; a~append(e~row); shown[e~row["id"]] = .true; end; d["attached"] = a; d["notShown"] = .CasesDesk~num(c["attached"]~items - a~items)
  /* an entry about something that the role may not see tells that there is one, and not what */
  h = .array~new; do e over c["history"]; q = .directory~new; do k over e~allIndexes; q[k] = e[k]; end; if q~hasIndex("attached") then if \shown~hasIndex(q["attached"]) then do; q~remove("attached"); q["notShown"] = .RulesSay~bool(.true); end; q["n"] = .CasesDesk~num(q["n"]); q["policyVersion"] = .CasesDesk~num(q["policyVersion"]); h~append(q); end
  d["history"] = h; d["chainWhole"] = .RulesSay~bool(self~whole(c)); return d
::method brief private
  use strict arg c
  d = .directory~new; d["case"] = c["id"]; do k over .array~of("kind", "state", "priority", "secrecy", "opened", "updated", "owner", "ownerRole", "policy"); if c[k] \== "" then d[k] = c[k]; end; d["policyVersion"] = .CasesDesk~num(c["policyVersion"]); d["revision"] = .CasesDesk~num(c["revision"]); return d
::method next
  expose f
  use strict arg g
  if \f~names(g, "", "case role") then return self~invalid; c = self~mine(g); if \c~hasIndex("view") then return c; if c["view"]~shellOnly then return self~shell(c); role = g["role"]~string~upper
  p = self~policy(c["policy"], c["policyVersion"]~string); o = self~object(c); open_ = .array~new; blocked = .array~new; others = .array~new
  do a over p~actions
    r = p~stepFor(c["kind"], c["state"], a, role); who = self~whoMay(p, c, a)
    if r == .nil then do; if who~items > 0 then do; q = .directory~new; q["do"] = a; q["roles"] = who; others~append(q); end; iterate; end
    q = .directory~new; q["do"] = a; q["to"] = r["to"]; q["rule"] = r["id"]; miss = self~missing(o, r); if miss~items = 0 then open_~append(q); else do; q["missing"] = miss; blocked~append(q); end
  end
  d = self~brief(c); d["status"] = "DONE"; d["open"] = open_; d["blocked"] = blocked; d["othersMay"] = others; d["ended"] = .RulesSay~bool(p~ends~hasItem(c["state"])); return d
::method whoMay private
  use strict arg p, c, act
  a = .array~new; do r over p~roles; if p~stepFor(c["kind"], c["state"], act, r) \== .nil then a~append(r); end; if p~stepFor(c["kind"], c["state"], act, p~other) \== .nil then a = .array~of("any role"); return a
::method missing private
  use strict arg o, r
  a = .array~new; do q over r["needs"]; if \o~hasElement(q["what"], .CasesPolicy~star(q["sort"])) then do; m = .directory~new; m["what"] = q["what"]; if q["sort"] \== "" then m["sort"] = q["sort"]; a~append(m); end; end; return a
/* ---- changes */
::method open
  expose store now f
  use strict arg g
  if \f~names(g, "", "case policy kind by role owner ownerRole key") then return self~invalid
  id = f~code(g, "", "case", "", .true); n = f~code(g, "", "policy", "", .true)~upper; kind = f~code(g, "", "kind", "", .true)~upper; by = f~code(g, "", "by", "", .true); role = f~code(g, "", "role", "", .true)~upper; owner = f~code(g, "", "owner"); oRole = f~code(g, "", "ownerRole")~upper; x = f~code(g, "", "key"); if \f~ok then return self~invalid
  was = self~load(self~key(id)); if was \== .nil then do; if \was~hasIndex("erased") then do; z = self~again(was, g, "open"); if z \== .nil then return z; end; return .CasesDesk~failed("CONFLICT", "the number" id "is taken"); end
  p = self~policy(n); if p == .nil then return .CasesDesk~failed("NOT_FOUND", "there is no policy" n); total = self~count; if total >= self~most then return .CasesDesk~failed("INVALID_ARGUMENT", "an account has at most" self~most "cases")
  at = .EffectsForm~momentOf(now); r = .RelationshipCaseEngine~new(self~release(p))~openCase(.RelationshipCaseOpenRequest~new(id, kind, by, role, at, owner, oRole))
  if \r~ok then do; d = .directory~new; d["status"] = "NO_RULE"; d["inWords"] = "The policy does not say that the role" role "opens a case of the kind" kind"."; return d; end
  o = r~value; c = .directory~new; c["id"] = id; c["kind"] = kind; c["state"] = o~state; c["priority"] = o~priority; c["secrecy"] = o~visibilityClass; c["owner"] = o~ownerId; c["ownerRole"] = o~ownerRole; c["opened"] = now; c["updated"] = now; c["revision"] = 0; c["policy"] = n; c["policyVersion"] = p~version; c["attached"] = .array~new; c["history"] = .array~new; c["keys"] = .array~new
  rule = p~openFor(kind, role); x = self~entry(c, "OPENED", by, role, "", c["state"], "", rule["id"]); v = self~seen(c, role)
  if v == .nil then d = self~afterwards(c); else if v~shellOnly then d = self~afterwards(c); else d = self~brief(c); d["status"] = "OPENED"; if \self~keep(c, g, "open", d, .true) then return .CasesDesk~failed("INTERNAL", "the case could not be stored"); return d
/* a role that opens a case which it may not see learns the number and no more */
::method afterwards private
  use strict arg c
  d = .directory~new; d["case"] = c["id"]; d["inWords"] = "The case is open. This role may not see it."; return d
::method attach
  expose now f
  use strict arg g
  if \f~names(g, "", "case by role id what sort relation system ref secrecy standing key") then return self~invalid; c = self~mine(g); id = f~code(g, "", "id", "", .true); by = f~code(g, "", "by", "", .true); what = f~code(g, "", "what", "", .true)~upper; sort = f~code(g, "", "sort", "", .true)~upper; rel = f~code(g, "", "relation", "ABOUT")~upper; sys = f~code(g, "", "system", "", .true)~upper; ref = f~code(g, "", "ref", "", .true); sec = f~word(g, "", "secrecy", .CasesPolicy~secrecies, "INTERNAL"); standing = f~word(g, "", "standing", "REFERENCE OBSERVATION ASSESSMENT DECISION", "REFERENCE"); x = f~code(g, "", "key"); if \f~ok then return self~invalid
  if \c~hasIndex("view") then return c; if c["view"]~shellOnly then return self~shell(c); z = self~again(c, g, "attach"); if z \== .nil then return z; role = g["role"]~string~upper; d = .directory~new; d["case"] = c["id"]
  if c["attached"]~items >= self~perCase then return .CasesDesk~failed("INVALID_ARGUMENT", "a case has at most" self~perCase "things attached")
  do e over c["attached"]; if e["id"]~upper == id~upper then return .CasesDesk~failed("CONFLICT", "this case has" id "already"); end
  p = self~policy(c["policy"], c["policyVersion"]~string); at = .EffectsForm~momentOf(now); e = .RelationshipCaseElement~new(id, what, sort, rel, sys, ref, standing, at, sec)~seal; o = self~object(c); r = .RelationshipCaseEngine~new(self~release(p))~attachElement(o, e, by, role, at)
  if \r~ok then do; w = p~attachFor(c["kind"], c["state"], what, sort, role)
    if w == .nil then do; d["status"] = "NO_RULE"; d["inWords"] = "The policy does not say whether the role" role "may attach" what sort "to a case in" c["state"]"."; end; else do; d["status"] = "FORBIDDEN"; d["decided"] = .true; d["rule"] = w["id"]; d["inWords"] = "The rule" w["id"] "forbids the role" role "to attach" what sort "here."; end; return d; end
  q = .directory~new; q["id"] = id; q["what"] = what; q["sort"] = sort; q["relation"] = rel; q["system"] = sys; q["ref"] = ref; q["secrecy"] = sec; q["standing"] = standing; q["at"] = now; q["by"] = by; q["role"] = role; c["attached"]~append(q); w = p~attachFor(c["kind"], c["state"], what, sort, role)
  x = self~entry(c, "ATTACHED", by, role, c["state"], c["state"], id, w["id"]); if what == "SUBJECT" then x = self~subject(sys, ref, c["id"], .true)
  d["status"] = "ATTACHED"; d["id"] = id; d["revision"] = .CasesDesk~num(c["revision"]); if \self~keep(c, g, "attach", d) then return .CasesDesk~failed("INTERNAL", "the case could not be stored"); return d
::method step
  expose now f
  use strict arg g
  if \f~names(g, "", "case by role do key ifState") then return self~invalid; c = self~mine(g); act = f~code(g, "", "do", "", .true)~upper; by = f~code(g, "", "by", "", .true); if_ = f~code(g, "", "ifState")~upper; x = f~code(g, "", "key"); if \f~ok then return self~invalid
  if \c~hasIndex("view") then return c; if c["view"]~shellOnly then return self~shell(c); z = self~again(c, g, "step"); if z \== .nil then return z; role = g["role"]~string~upper; d = .directory~new; d["case"] = c["id"]; d["do"] = act; d["state"] = c["state"]
  if if_ \== "" then if if_ \== c["state"] then return .CasesDesk~failed("CONFLICT", "the case is in" c["state"]", not in" if_)
  if c["history"]~items >= 1000 then return .CasesDesk~failed("INVALID_ARGUMENT", "a case has at most 1000 entries in its history")
  p = self~policy(c["policy"], c["policyVersion"]~string); at = .EffectsForm~momentOf(now); o = self~object(c); r = .RelationshipCaseEngine~new(self~release(p))~transition(o, .RelationshipCaseCommand~new("Q", act, by, role, at)); w = p~stepFor(c["kind"], c["state"], act, role)
  if \r~ok then do
    if w \== .nil then do; d["status"] = "MISSING"; d["rule"] = w["id"]; d["missing"] = self~missing(o, w); d["inWords"] = "The step is possible as soon as what is missing is attached."; return d; end
    who = self~whoMay(p, c, act); if who~items > 0 then do; d["status"] = "OTHER_ROLE"; d["roles"] = who; d["inWords"] = "The policy leaves this step to another role."; return d; end
    d["status"] = "NO_RULE"; d["inWords"] = "The policy knows no step" act "from" c["state"] "for a case of the kind" c["kind"]"."; return d
  end
  from = c["state"]; c["state"] = o~state; x = self~entry(c, "MOVED", by, role, from, c["state"], "", w["id"], act)
  d["status"] = "MOVED"; d["decided"] = .true; d["from"] = from; d["state"] = c["state"]; d["rule"] = w["id"]; d["ended"] = .RulesSay~bool(p~ends~hasItem(c["state"])); d["revision"] = .CasesDesk~num(c["revision"]); if \self~keep(c, g, "step", d) then return .CasesDesk~failed("INTERNAL", "the case could not be stored"); return d
::method erase
  expose store now f
  use strict arg g
  if \f~names(g, "", "case by role") then return self~invalid; c = self~mine(g); by = f~code(g, "", "by", "", .true); if \f~ok then return self~invalid; if \c~hasIndex("view") then return c; if c["view"]~shellOnly then return self~shell(c)
  do e over c["attached"]; if e["what"] == "SUBJECT" then x = self~subject(e["system"], e["ref"], c["id"], .false); end; d = .directory~new; d["erased"] = now~left(10); if \store~put(self~key(c["id"]), .RulesSay~json(d)) then return .CasesDesk~failed("INTERNAL", "the case could not be erased"); x = self~line(c, .false)
  d = .directory~new; d["status"] = "ERASED"; d["case"] = c["id"]; return d
/* ---- writing */
::method entry private
  expose now
  use strict arg c, what, by, role, from, to, id, rule, act = ""
  c["revision"] = c["revision"]~string + 1; c["updated"] = now; h = c["history"]; e = .directory~new; e["n"] = h~items + 1; e["at"] = now; e["what"] = what; e["by"] = by; e["role"] = role; if from \== "" then e["from"] = from; e["to"] = to; if id \== "" then e["attached"] = id; if act \== "" then e["do"] = act; e["rule"] = rule; e["policyVersion"] = c["policyVersion"]
  prior = ""; if h~items > 0 then prior = h[h~items]["sha256"]; e["sha256"] = .CasesDesk~link(prior, e); h~append(e); return .true
::method link class
  use strict arg prior, e
  t = prior; do k over .array~of("n", "at", "what", "by", "role", "from", "to", "attached", "do", "rule", "policyVersion"); if e~hasIndex(k) then t = t || "0a"x || k || "=" || e[k]~string; end; return self~sha(t)
::method whole private
  use strict arg c
  prior = ""; i = 0; do e over c["history"]; i = i + 1; if e["n"]~string \= i then return .false; if .CasesDesk~link(prior, e) \== e["sha256"] then return .false; prior = e["sha256"]; end; return i > 0
/* the same key again: the same answer. Another request under it: refused */
::method again private
  use strict arg c, g, op
  if g["key"] == .nil then return .nil; k = g["key"]~string; t = .CasesDesk~sha(op .RulesSay~json(self~numbers(g)))
  do q over c["keys"]; if q["key"] \== k then iterate; if q["request"] \== t then return .CasesDesk~failed("CONFLICT", "the key" k "was used for another request"); d = .json~new~fromJson(q["answer"]); d = self~typed(d); d["again"] = .RulesSay~bool(.true); return d; end; return .nil
::method typed private
  use strict arg v
  if v~isA(.JSONBoolean) then return .RulesSay~bool(v~string == 1); if v~isA(.Array) then do; a = .array~new; do z over v; a~append(self~typed(z)); end; return a; end
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = self~typed(v[k]); end; return d; end; if .EffectsForm~isNumber(v) then return .CasesDesk~num(v); return v~string
::method keep private
  expose store
  use strict arg c, g, op, d, new = .false
  if g["key"] \== .nil then do; q = .directory~new; q["key"] = g["key"]~string; q["request"] = .CasesDesk~sha(op .RulesSay~json(self~numbers(g))); z = .directory~new; do k over d~allIndexes; if k \== "decided" then z[k] = d[k]; end; q["answer"] = .RulesSay~json(z); c["keys"]~append(q); if c["keys"]~items > 50 then x = c["keys"]~delete(1); end
  x = c~remove("view"); if \store~put(self~key(c["id"]), .RulesSay~json(c)) then return .false; return self~line(c, .true, new)
/* ---- lists: one line for each case, in 64 parts, so that a change writes little */
::method part private
  use strict arg id
  return "X|" || (x2d(.CasesDesk~sha(id~upper)~left(2)) // 64)
::method line private
  expose store
  use strict arg c, here, new = .false
  k = self~part(c["id"]); t = store~get(k); if t == .nil then t = ""; out = .array~new; do z over t~makeArray; if z~word(1)~upper \== c["id"]~upper then out~append(z); end
  if here then out~append(c["id"] c["kind"] c["state"] dash(c["owner"]) dash(c["ownerRole"]) c["priority"] c["updated"] c["policy"]); ok = store~put(k, out~makeString("L", "0a"x)); if ok & new then ok = store~put("N", self~count + 1); if ok & \here then ok = store~put("N", max(0, self~count - 1)); return ok
dash: procedure; use arg t; if t == "" then return "-"; return t
::method count private
  expose store
  n = store~get("N"); if n == .nil then return 0; return n
::method subject private
  expose store
  use strict arg sys, ref, id, here
  k = "S|"sys"|"ref; t = store~get(k); if t == .nil then t = ""; out = ""; do w over t~makeArray(" "); if w~upper \== id~upper then out = strip(out w); end; if here then out = strip(out id); if out == "" then return store~remove(k); return store~put(k, out)
::method find
  expose store f
  use strict arg g
  if \f~names(g, "", "role system ref state kind owner priority notEnded limit") then return self~invalid; role = f~code(g, "", "role", "", .true)~upper; sys = f~code(g, "", "system")~upper; ref = f~code(g, "", "ref"); want = .directory~new; do k over .array~of("state 3", "kind 2", "priority 6"); v = f~code(g, "", k~word(1))~upper; if v \== "" then want[k~word(2)] = v; end; v = f~code(g, "", "owner"); if v \== "" then want[4] = v; open_ = f~flag(g, "", "notEnded") == 1; limit = f~number(g, "", "limit", 1, 50, 20, .true)
  if (sys == "") \== (ref == "") then x = f~bad("ref", "system and ref belong together"); if \f~ok then return self~invalid; lines = .array~new
  if sys \== "" then do; t = store~get("S|"sys"|"ref); if t == .nil then t = ""; do id over t~makeArray(" "); y = store~get(self~part(id)); if y \== .nil then do z over y~makeArray; if z~word(1)~upper == id~upper then lines~append(z); end; end; end
  else do i = 0 to 63; y = store~get("X|"i); if y \== .nil then do z over y~makeArray; if z \== "" then lines~append(z); end; end
  fit = .array~new; ends = .directory~new
  do z over lines; good = .true; do n over want~allIndexes; if z~word(n) \== want[n] then good = .false; end; if \good then iterate; if open_ then do; n = z~word(8); if \ends~hasIndex(n) then ends[n] = self~policy(n)~ends; if ends[n]~hasItem(z~word(3)) then iterate; end; fit~append(z~word(7) z); end
  /* the oldest change first: what has waited longest */
  fit~sort; a = .array~new; hidden = 0; looked = 0
  do z over fit; if a~items >= limit | looked >= 100 then leave; looked = looked + 1; c = self~load(self~key(z~word(2))); if c == .nil then iterate; if c~hasIndex("erased") then iterate; v = self~seen(c, role); if v == .nil then iterate
    if v~shellOnly then do; if want~items > 0 | open_ then iterate; q = .directory~new; q["case"] = c["id"]; q["restricted"] = .RulesSay~bool(.true); end; else q = self~brief(c); a~append(q); end
  d = .directory~new; d["status"] = "DONE"; d["cases"] = a; d["more"] = .RulesSay~bool(looked < fit~items); return d
