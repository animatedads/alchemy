/* RulesDuty.cls -- what an endpoint or a process says of the data it uses and
 *  of the decision it makes, and what follows from it under UK GDPR articles
 *  22A to 22D (in force since 5 February 2026) and EU GDPR article 22.
 *  A refusal here is for what those articles forbid. What nobody has said is
 *  asked, never assumed. This is a tool, not legal advice.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesSay.cls"
::requires "RulesEndpoint.cls"

::class RulesDuty public
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-23"
::constant known "about effect decides law basis condition purpose contact keepDays fields children withhold"
::constant bases "CONTRACT LAW EXPLICIT_CONSENT CONSENT VITAL_INTERESTS PUBLIC_TASK LEGITIMATE_INTERESTS RECOGNISED_INTERESTS"
::constant classes "NONE PERSONAL SPECIAL CRIMINAL"

/* the shape of data: "" or what is wrong. names: the fields there are */
::method problem class
  use strict arg d, names
  if \d~isA(.Directory) then return "data is an object"
  do k over d~allIndexes; if wordpos(k, self~known) = 0 then return "data has a property that is not known:" k "(known:" self~known || ")"; end
  do p over .array~of("about PEOPLE NOBODY", "effect SIGNIFICANT MINOR", "decides MACHINE PERSON", "condition EXPLICIT_CONSENT PUBLIC_INTEREST", "basis" self~bases)
    parse var p k words; if d[k] == .nil then iterate
    if wordpos(d[k]~string, words) = 0 then return "data" k "is one of:" words~changeStr(" ", ", ")
  end
  if d["law"] \== .nil then do; if \d["law"]~isA(.Array) then return "data law is a list of UK and EU"; do x over d["law"]; if wordpos(x~string, "UK EU") = 0 then return "data law is a list of UK and EU"; end; end
  if d["keepDays"] \== .nil then do; n = d["keepDays"]~string; if \n~datatype("W") then return "data keepDays is a whole number"; if n < 0 | n > 36500 then return "data keepDays is 0 to 36500"; end
  do k over .array~of("purpose", "contact"); if d[k] \== .nil then do; if d[k]~isA(.Directory) | d[k]~isA(.Array) then return "data" k "is text"; if d[k]~string~strip == "" | d[k]~string~length > 500 then return "data" k "is text of 1 to 500 characters"; end; end
  if d["fields"] \== .nil then do
    if \d["fields"]~isA(.Directory) then return "data fields is an object: field to" self~classes~changeStr(" ", ", ")
    do f over d["fields"]~allIndexes~sort; if \names~hasItem(f) then return "data fields names a field that is not there:" f; if wordpos(d["fields"][f]~string, self~classes) = 0 then return "data fields" f "is one of:" self~classes~changeStr(" ", ", "); end
  end
  if d["withhold"] \== .nil then if \d["withhold"]~isA(.Array) then return "data withhold is a list of rule ids"
  return ""

::method people class
  use strict arg d
  if \d~isA(.Directory) then return .false
  return d["about"]~string == "PEOPLE"
/* a decision about a person, significant, and no person takes it */
::method solely class
  use strict arg d
  if \self~people(d) then return .false
  return d["effect"]~string == "SIGNIFICANT" & d["decides"]~string \== "PERSON"

/* x: data; names (all fields); used (a set, or .nil when it is not known);
   goes (arrays of who, kind, names); acts (a machine carries the decision
   out); person (a person step comes before that); early (steps that can end
   the run before the person); more (classes of fields of other endpoints) */
::method look class
  use strict arg x
  out = .array~new; d = x["data"]; if d == .nil then d = .directory~new
  cls = .directory~new; if d["fields"] \== .nil then do f over d["fields"]~allIndexes; cls[f] = d["fields"][f]~string; end
  special = .false; do f over cls~allIndexes; if cls[f] == "SPECIAL" then special = .true; end; if x["special"] then special = .true
  law = .array~new; if d["law"] \== .nil then do y over d["law"]; law~append(y~string); end
  basis = ""; if d["basis"] \== .nil then basis = d["basis"]~string; cond = ""; if d["condition"] \== .nil then cond = d["condition"]~string
  if self~solely(d) then do
    if special & cond == "" then self~add(out, "ERROR", "SPECIAL_DATA", "a significant decision by a machine that uses special category data needs explicit consent, or a contract or law together with a substantial public interest: UK GDPR 22B(2) and (3), EU GDPR 22(4)", "condition")
    if special & cond == "PUBLIC_INTEREST" & wordpos(basis, "CONTRACT LAW") = 0 then self~add(out, "ERROR", "SPECIAL_DATA", "the condition of public interest also needs that the decision is necessary for a contract, or required or authorised by law: UK GDPR 22B(3)", "basis")
    if law~hasItem("UK") & basis == "RECOGNISED_INTERESTS" then self~add(out, "ERROR", "BASIS_NOT_ALLOWED", "recognised legitimate interests cannot be the basis of a significant decision by a machine: UK GDPR 22B(4)", "basis")
    if law~hasItem("EU") & basis \== "" & wordpos(basis, "CONTRACT LAW EXPLICIT_CONSENT") = 0 then self~add(out, "ERROR", "BASIS_NOT_ALLOWED", "in the EU a significant decision by a machine needs a contract, a law or explicit consent: EU GDPR 22(2)", "basis")
    if d["contact"] == .nil then self~add(out, "ERROR", "NO_CONTACT", "people must be able to give their view, to get a person, and to challenge the decision: UK GDPR 22C(2), EU GDPR 22(3). Say where", "contact")
    self~add(out, "NOTE", "ASSESSMENT", "significant decisions by a machine on a larger scale need a data protection impact assessment: article 35. This program does not make one")
    if d["children"]~string == 1 then self~add(out, "WARNING", "CHILDREN", "the decision can be about children: say it in words that they understand, and consider whether a person should decide")
  end
  if self~people(d) & d["decides"]~string == "PERSON" then do
    if x["acts"] & \x["person"] then self~add(out, "ERROR", "NO_PERSON", "data says that a person decides, but the machine carries the decision out before a person has seen it: UK GDPR 22A(1)(a)", "decides")
    if x["early"]~items > 0 then self~add(out, "WARNING", "MACHINE_CAN_END_IT", "a person decides at the end, but the machine can already say no at" x["early"]~makeString("L", ", ") || ". For those people the machine decided: give them the notice and the same rights")
  end
  if self~people(d) & special & cond == "" & \self~solely(d) then self~add(out, "WARNING", "SPECIAL_DATA", "special category data needs a condition of article 9", "condition")
  /* who gets what */
  do g over x["goes"]
    bad = .array~new; do f over g[3]; if cls[f] == "SPECIAL" | cls[f] == "CRIMINAL" then bad~append(f); end
    if bad~items > 0 then self~add(out, "WARNING", "SENSITIVE_DATA_LEAVES", bad~makeString("L", ", ") "goes to" g[2] g[1])
  end
  if x["used"] \== .nil & self~people(d) then do f over x["names"]; if \x["used"]~hasIndex(f) then self~add(out, "WARNING", "NOT_USED", f "is asked for and nothing uses it. Leave it out: article 5(1)(c)"); end
  /* what nobody has said */
  if d["about"] == .nil then do; self~add(out, "ASK", "ABOUT", "Is this decision about a person?", "about"); return out; end
  if \self~people(d) then return out
  if d["effect"] == .nil then self~add(out, "ASK", "EFFECT", "Does the decision change somebody's legal position, or matter to them as much as that? Examples: credit, a job, a benefit, housing, health care, insurance. If you are not sure, take SIGNIFICANT.", "effect")
  if d["decides"] == .nil then self~add(out, "ASK", "DECIDES", "Who decides: the machine alone, or a person who looks at the case before anything happens and can decide otherwise? Setting the rules beforehand does not make it a person's decision.", "decides")
  if d["law"] == .nil then self~add(out, "ASK", "LAW", "Where are these people: in the UK, in the EU, or both?", "law")
  if basis == "" then self~add(out, "ASK", "BASIS", "What is your lawful basis for using their data?", "basis")
  if d["purpose"] == .nil then self~add(out, "ASK", "PURPOSE", "What is the data used for? One sentence; people will read it.", "purpose")
  do f over x["names"]; if \cls~hasIndex(f) then self~add(out, "ASK", "CLASS", "What kind of data is" f || "? SPECIAL is health, ethnic origin, religion, politics, trade union, sex life or orientation, genetic or biometric data.", "fields." || f); end
  if d["keepDays"] == .nil then self~add(out, "ASK", "KEEP", "For how many days do you keep the receipt of a decision? Long enough for a challenge, and no longer than you need.", "keepDays")
  if d["children"] == .nil then self~add(out, "ASK", "CHILDREN", "Can the decision be about children?", "children")
  return out
::method add class private
  use strict arg out, sev, code, why, key = ""
  f = .RulesEndpoint~finding(sev, code, "", why); if key \== "" then f["key"] = key; out~append(f)

/* ---- the notice for the person: UK GDPR 22C(2)(a). In plain words ---- */
/* r: what was decided. results, used, reasons: arrays of text. hidden: is
   something left out. */
::method notice class
  use strict arg d, title, day, results, used, reasons, hidden, assumed, minds = (.array~new)
  nl = "0A"x; t = "A decision about you:" title || nl || "Date:" .RulesField~pretty("DATE", day) || nl || nl || "The result" || nl
  do x over results; t = t || "-" x || nl; end
  if d["decides"]~string == "PERSON" then t = t || nl || "This result was worked out by a computer program with fixed rules. A person decides." || nl
  else t = t || nl || "How it was made" || nl || "A computer program made this decision with fixed rules. No person looked at your case." || nl
  if minds~items > 0 then do      /* what a model answered is not a fixed rule */
    t = t~changeStr("A computer program made this decision with fixed rules. No person looked at your case.", "A computer program made this decision with fixed rules and with the help of an AI model. No person looked at your case.")~changeStr("This result was worked out by a computer program with fixed rules. A person decides.", "This result was worked out by a computer program with fixed rules and with the help of an AI model. A person decides.")
    t = t || nl || "What the AI model did" || nl; do x over minds; t = t || "-" x || nl; end; t = t || "The rules then used the answer. An AI model can be wrong." || nl
  end
  if reasons~items > 0 then do; t = t || nl || "What decided it" || nl; do x over reasons; t = t || "-" x || nl; end; end
  if hidden then t = t || nl || "One or more reasons are not described here, because that would help people to get round a check. A person can look at them for you." || nl
  if used~items > 0 then do; t = t || nl || "The information that was used" || nl; do x over used; t = t || "-" x || nl; end; end
  if assumed~items > 0 then do; t = t || nl || "This was not known and was assumed" || nl; do x over assumed; t = t || "-" x || nl; end; end
  if d["purpose"] \== .nil then t = t || nl || "Why we use your information:" d["purpose"]~string || nl
  t = t || nl || "If you do not agree" || nl || "You can tell us your view and give us more information. You can ask that a person looks at the decision and can change it. You can challenge the decision." || nl
  if d["contact"] \== .nil then t = t || "Write to:" d["contact"]~string || nl
  t = t || "We answer without undue delay, and within one month."
  return t
