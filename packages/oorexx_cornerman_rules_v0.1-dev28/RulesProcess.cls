/* RulesProcess.cls -- a chain of checks and calls. Four kinds of step:
 *    ask     one of our endpoints decides
 *    get     something is read from an API of the customer
 *    person  the run waits for a person
 *    do      an API call that changes something
 *  Only the results named in go go on. All checks come before the first do. A do
 *  is sent once. Each step gets what its "with" lists and nothing else.
 *  This class says whether a definition holds together, and keeps the values of a run.
 *  RulesDesk runs it.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesDuty.cls"
::requires "RulesGateway.cls"
::requires "RulesBook.cls"
::requires "RulesQuestions.cls"

::class RulesProcess public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-23"
::constant known "process title parameters steps targets data"
::attribute problem get
::attribute fields get          /* "input.x" or "step.x" -> RulesField */
::attribute steps get
::attribute asked get           /* endpoint names */
::attribute goes get            /* arrays of who, kind, names of input fields */
::attribute used get            /* input fields that a step uses */
::attribute early get           /* asks before the person that can stop the run */
::attribute person get          /* is there a person between the last check and the first do */
::attribute acts get
::attribute names get
::attribute required get

/* see: a routine-like object with outputsOf(name): name -> RulesField, or .nil */
::method init
  expose problem fields steps asked goes used early person acts names required d
  use strict arg d, see
  problem = ""; fields = .directory~new; steps = .array~new; asked = .array~new; goes = .array~new; used = .set~new; early = .array~new; person = .false; acts = .false; names = .array~new; required = .array~new
  if \d~isA(.Directory) then do; problem = "a process is a JSON object"; return; end
  do k over d~allIndexes; if wordpos(k, self~known) = 0 then do; problem = "a property that is not known:" k "(known:" self~known || ")"; return; end; end
  if d["process"] == .nil then do; problem = "a process needs a name"; return; end
  if \.RulesBook~goodName(d["process"]~string) then do; problem = "a process name has 1 to 60 letters, digits, . _ or -"; return; end
  if d["parameters"] \== .nil then do
    if \d["parameters"]~isA(.Array) then do; problem = "parameters is a list"; return; end
    do p over d["parameters"]
      f = self~field(p, .array~of("required")); if problem \== "" then return
      if names~hasItem(f~name) then do; problem = "two parameters have the name" f~name; return; end
      names~append(f~name); fields["input." || f~name] = f; if p["required"]~string == 1 then required~append(f~name)
    end
  end
  if d["data"] \== .nil then do; problem = .RulesDuty~problem(d["data"], names); if problem \== "" then return; end
  targets = d["targets"]; if targets == .nil then targets = .directory~new
  if \targets~isA(.Directory) then do; problem = "targets is an object"; return; end
  if \d["steps"]~isA(.Array) then do; problem = "a process needs steps, a list"; return; end
  if d["steps"]~items = 0 | d["steps"]~items > 40 then do; problem = "a process has 1 to 40 steps"; return; end
  ids = .set~new; lastCheck = ""; waits = .array~new; seenPerson = .false; sinceCheck = .false
  do s over d["steps"]
    if \s~isA(.Directory) then do; problem = "a step is not an object"; return; end
    if s["id"] == .nil then do; problem = "a step has no id"; return; end
    id = s["id"]~string; if \.RulesBook~goodName(id) | id~pos(".") > 0 | id == "input" then do; problem = "a step id has 1 to 60 letters, digits, _ or -, and is not input:" id; return; end
    if ids~hasIndex(id) then do; problem = "two steps have the id" id; return; end
    kind = ""; do k over .array~of("ask", "get", "person", "do"); if s[k] \== .nil then do; if kind \== "" then do; problem = "step" id "is both" kind "and" k; return; end; kind = k; end; end
    if kind == "" then do; problem = "step" id "is none of ask, get, person and do"; return; end
    may = "id title with" kind; select; when kind == "ask" then may = may "by go"; when kind == "get" then may = may "take"; when kind == "person" then may = may "answers go days"; otherwise may = may "method take body"; end
    do k over s~allIndexes; if wordpos(k, may) = 0 then do; problem = "step" id "has a property that is not known:" k; return; end; end
    w = s["with"]; if w == .nil then w = .directory~new; if \w~isA(.Directory) then do; problem = "step" id "with is an object: name to input.NAME or STEP.NAME"; return; end
    mine = .array~new
    do n over w~allIndexes~sort
      if w[n]~isA(.Directory) then do; if w[n]~items \= 1 | \w[n]~hasIndex("is") then do; problem = "step" id "with" n "is text such as input.age, or an object with is and a fixed value"; return; end; iterate; end
      at = w[n]~string; if \fields~hasIndex(at) then do; problem = "step" id "with" n || ":" at "is not there. It is input.NAME, or STEP.NAME of a step before this one"; return; end
      if at~left(6) == "input." then do; used~put(at~substr(7)); mine~append(at~substr(7)); end
    end
    x = .directory~new; x["id"] = id; x["kind"] = kind; x["with"] = w; x["step"] = s; steps~append(x)
    if acts & kind \== "do" then do; problem = "step" id "checks after something was already done. Put every check before the first do"; return; end
    select
      when kind == "ask" then do
        e = s["ask"]~string; if \asked~hasItem(e) then asked~append(e)
        o = see~outputsOf(e); if o == .nil then do; problem = "step" id "asks an endpoint that is not there, or that cannot be read:" e; return; end
        if .RulesBook~isError(o) then do; problem = "step" id || ":" o["detail"]; return; end
        by = ""; if s["by"] \== .nil then by = s["by"]~string; else if o["names"]~items = 1 then by = o["names"][1]
        if by == "" then do; problem = "step" id "needs by: which result decides whether it goes on (" || o["names"]~makeString("L", ", ") || ")"; return; end
        if \o["names"]~hasItem(by) then do; problem = "step" id "goes by a result that" e "does not have:" by; return; end
        do n over w~allIndexes; if \o["takes"]~hasItem(n) then do; problem = "step" id "gives" e "something that it does not take:" n; return; end; end
        do n over o["needs"]; if \w~hasIndex(n) then do; problem = "step" id "does not give" e "what it needs:" n; return; end; end
        x["by"] = by; self~goOf(x, s, o["fields"][by], id); if problem \== "" then return
        do n over o["names"]; fields[id || "." || n] = o["fields"][n]; end
        if \seenPerson then early~append(id); sinceCheck = .false; goes~append(.array~of(e, "the endpoint", mine))
      end
      when kind == "get" | kind == "do" then do
        t = s[kind]~string; if \targets~hasIndex(t) then do; problem = "step" id "uses a target that is not there:" t; return; end
        problem = .RulesGateway~target(t, targets[t], w); if problem \== "" then do; problem = "step" id || ":" problem; return; end
        do k over .array~of("rest", "query", "methods", "send", "back"); if targets[t][k] \== .nil then do; problem = "target" t "of a process cannot have" k; return; end; end
        x["target"] = targets[t]; x["take"] = .directory~new; goes~append(.array~of(t, "the API", mine))
        if s["take"] \== .nil then do
          if \s["take"]~isA(.Directory) then do; problem = "step" id "take is an object: name to from, type and limits"; return; end
          do n over s["take"]~allIndexes~sort
            y = s["take"][n]; if \y~isA(.Directory) then do; problem = "step" id "take" n "is not an object"; return; end
            y = y~copy; if y["name"] \== .nil then do; problem = "step" id "take" n "has a name already"; return; end; y["name"] = n; from = n; if y["from"] \== .nil then from = y["from"]~string
            f = self~field(y, .array~of("from")); if problem \== "" then do; problem = "step" id "take:" problem; return; end
            x["take"][n] = .array~of(from, f); fields[id || "." || n] = f
          end
        end
        if kind == "get" then do; if x["take"]~items = 0 then do; problem = "step" id "reads something and takes nothing from it"; return; end; sinceCheck = .false; end
        else do
          m = "POST"; if s["method"] \== .nil then m = s["method"]~string; if wordpos(m, "POST PUT PATCH DELETE") = 0 then do; problem = "step" id "method is POST, PUT, PATCH or DELETE"; return; end; x["method"] = m
          b = .array~new; if s["body"] == .nil then b = w~allIndexes~sort; else if s["body"]~isA(.Array) then do n over s["body"]; b~append(n~string); end; else do; problem = "step" id "body is a list of names of with"; return; end
          do n over b; if \w~hasIndex(n) then do; problem = "step" id "body names something that with does not have:" n; return; end; end; x["body"] = b
          if \acts then person = seenPerson & sinceCheck; acts = .true
        end
      end
      otherwise do
        if s["person"]~string~strip == "" | s["person"]~string~length > 1000 then do; problem = "step" id "person is the question, 1 to 1,000 characters"; return; end
        a = .array~of("yes", "no"); if s["answers"] \== .nil then do; if \s["answers"]~isA(.Array) then do; problem = "step" id "answers is a list"; return; end; a = .array~new; do y over s["answers"]; a~append(y~string); end; end
        if a~items < 2 then do; problem = "step" id "needs at least two answers: with one, nobody decides anything"; return; end
        q = .directory~new; q["name"] = "answer"; q["type"] = "STRING"; q["values"] = a; f = .RulesField~new(.RulesQuestion~rawOf(q)); if f~problem \== "" then do; problem = "step" id || ":" f~problem; return; end
        days = 7; if s["days"] \== .nil then days = s["days"]~string; if \days~datatype("W") then days = 0; if days < 1 | days > 90 then do; problem = "step" id "days is 1 to 90"; return; end; x["days"] = days
        fields[id || ".answer"] = f; self~goOf(x, s, f, id); if problem \== "" then return
        seenPerson = .true; sinceCheck = .true; goes~append(.array~of(id, "the person at", mine))
      end
    end
    ids~put(id)
  end
  /* each step that takes a basket reads all its rows again: many steps, fewer rows */
  do n over fields~allIndexes
    if fields[n]~type \== "ROWS" then iterate; k = 0; do x over steps; if x["kind"] \== "ask" then iterate; do t over x["with"]~allItems; if \t~isA(.Directory) then if t~string == n then k = k + 1; end; end
    if k > 0 then fields[n]~most = min(fields[n]~most, 400 % k)
  end

/* go: the results that go on. They must be there, and not all of them */
::method goOf private
  expose problem
  use strict arg x, s, f, id
  g = s["go"]; if \g~isA(.Array) then do; problem = "step" id "needs go: the results that go on. Every other result stops"; return; end
  if g~items = 0 then do; problem = "step" id "go is empty: nothing would ever go on"; return; end
  a = .array~new
  do v over g; r = f~read(.RulesSay~raw(v)); if r[1] \== "OK" then do; problem = "step" id "go:" r[2]; return; end; a~append(.RulesSay~json(.RulesSay~value(f, r[2]))); end
  if f~values \== .nil then do; all = .true; do v over f~values; if \a~hasItem(.RulesSay~json(.RulesSay~value(f, v))) then all = .false; end; if all then do; problem = "step" id "goes on whatever the result is: then it checks nothing"; return; end; end
  x["go"] = a

::method field private
  expose problem
  use strict arg p, without
  if \p~isA(.Directory) then do; problem = "a field is not an object"; return .nil; end
  y = p~copy; do k over without; y~remove(k); end
  f = .RulesField~new(.RulesQuestion~rawOf(y)); if f~problem \== "" then problem = f~problem; else if f~type == "RELATION" then problem = f~name "is a RELATION, and a process carries none"
  return f

/* the values for a step: name -> value. all: input.x and step.x -> value */
::method given class
  use strict arg x, all
  v = .directory~new
  do n over x["with"]~allIndexes; w = x["with"][n]; if w~isA(.Directory) then do; v[n] = w["is"]; iterate; end; if all~hasIndex(w~string) then v[n] = all[w~string]; end
  return v
/* what a target answered, read against take: an array of OK and the values, or NONE and why */
::method taken class
  use strict arg x, text
  if x["take"]~items = 0 then return .array~of("OK", .directory~new)
  text = .RulesText~clean(text); if .RulesText~twice(text) \== "" then return .array~of("NONE", "the answer has a name twice in one object")
  d = .RulesSay~read(text); if d == .nil then return .array~of("NONE", "the answer is not JSON")
  out = .directory~new
  do n over x["take"]~allIndexes~sort
    v = d; do k over x["take"][n][1]~makeArray("."); if \v~isA(.Directory) then do; v = .nil; leave; end; v = v[k]; if v == .nil then leave; end
    if v == .nil then return .array~of("NONE", "the answer has no" x["take"][n][1])
    f = x["take"][n][2]; if v~isA(.Directory) then return .array~of("NONE", x["take"][n][1] "is an object"); r = f~given(.RulesSay~rawList(v)); if r[1] \== "OK" then return .array~of("NONE", x["take"][n][1] "is not what is expected:" r[2])
    out[n] = .RulesSay~value(f, r[2])
  end
  return .array~of("OK", out)
