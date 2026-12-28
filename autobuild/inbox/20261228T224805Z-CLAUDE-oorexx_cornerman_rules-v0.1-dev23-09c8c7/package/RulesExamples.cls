/* RulesExamples.cls -- the part of RulesDesk that helps a customer leave old code: cases
 *  where a difference would show (each rule, and each limit with what lies beside it), and a
 *  program that runs the old code on them. The old code stays with the customer.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
::options digits 34
::requires "RulesSay.cls"
::requires "RulesBook.cls"
::requires "RulesJudge.cls"
::requires "RulesPaste.cls"

::class RulesExamples public mixinclass Object
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-24"
::constant examplesMost 200
::constant examplesWork 6600       /* rules heard for one set: the core does all its work on one activity */
::constant examplesLanguages "python javascript php oorexx"

::method examples
  use strict arg name, what = "", most = 100, asOf = "", language = ""
  if what == "" then what = "main"; if most == "" then most = 100
  if \most~datatype("W") then return self~failed("INVALID_ARGUMENT", "most is a whole number"); if most < 1 | most > self~examplesMost then return self~failed("INVALID_ARGUMENT", "most is 1 to" self~examplesMost)
  if language \== "" then if wordpos(language, self~examplesLanguages) = 0 then return self~failed("INVALID_ARGUMENT", "a program for the old code is written in one of" self~examplesLanguages~changeStr(" ", ", "))
  day = self~today; if asOf \== "" then day = .RulesField~date(asOf); if day == "" then return self~failed("INVALID_ARGUMENT", "as_of is not a date YYYY-MM-DD:" asOf)
  if what == "main" then do; w = self~make(name, "", 0); if \self~bad(w) then if w["problems"]~items > 0 then return self~failed("CONFLICT", "correct the rules first:" w["problems"][1]["message"]); end; else w = self~named(name, what)
  if self~bad(w) then return w
  m = .RulesExampleMaker~new(w, day, most, self~examplesWork); if m~problem \== "" then return self~failed("INVALID_ARGUMENT", m~problem)
  d = .directory~new; d["endpoint"] = name; d["of"] = what; d["asOf"] = .RulesField~pretty("DATE", day); d["examples"] = m~list; d["count"] = .RulesSay~num(m~list~items); d["notes"] = m~notes
  d["next"] = "Run the old code on these. At a difference ask the user which answer is right. If the rules are wrong, correct the rule. If the old code is wrong, keep the case with rules.case_put, so that it stays right."
  if language \== "" then do; p = .RulesOldCode~program(name, language, m, d["asOf"]); d["code"] = p["code"]; d["file"] = p["file"]; d["where"] = p["where"]; d~remove("examples"); end
  return d

/* the cases, in the order in which they say most: each rule, then its limits, then others */
::class RulesExampleMaker public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-24"
::attribute list get
::attribute notes get
::attribute problem get
::attribute outputs get
::method init
  expose list notes problem outputs e judge day most left work seen vals names meta questions seed known met won apply lists long makers off
  use strict arg w, day, most, work
  e = w["endpoint"]; meta = w["record"]["meta"]; questions = w["questions"]; judge = .RulesJudge~new(e); outputs = e~outputs; list = .array~new; notes = .array~new; problem = ""; seen = .set~new; lists = .array~new; makers = .directory~new; off = .false; long = .false; known = .directory~new; lost = .array~new; met = .set~new; seed = 20261224
  left = max(60, work % max(1, e~rules~items)); names = .array~new; vals = .directory~new
  do n over e~fields~allIndexes~sort
    if e~derived~hasIndex(n) then iterate; f = e~fields[n]
    if f~type == "RELATION" then do; if w["record"]["required"]~hasItem(n) then do; problem = "examples cannot be made yet for a parameter of type RELATION:" n; return; end; notes~append(n "is a table of rows and is left out"); iterate; end
    if f~list then do; lists~append(n); iterate; end                 /* its items are fields of their own */
    names~append(n); vals[n] = self~valuesOf(n, f)
  end
  if e~sums~items > 0 then most = min(most, 24)      /* a basket costs more than a number, to make and to write out */
  rows = self~rows; apply = self~appliesTo(rows); decided = .set~new; bases = .array~new
  do i = 1 to rows~items while left > 0 & list~items < most
    r = rows[i]; b = self~decisive(r, max(2, left % (3 * (rows~items - i + 1)))); if b == .nil then iterate; if \won then lost~append(bases~items + 1); bases~append(.array~of(r, b)); self~add(b)
  end
  /* the limits: first each that no case has met yet, then all of them for each rule, one after
     the other, so that no rule waits for all of another */
  todo = .array~of(0, 0)
  do pass = 1 to 2
    if pass = 2 then do z = 1 to lost~items while left > 0 & list~items < most; i = lost[z]; b = self~decisive(bases[i][1], max(24, left % (2 * (lost~items - z + 1))), .false); if won then do; bases[i][2] = b; self~add(b); end; end
    deep = 0; again = .true
    do while again
      deep = deep + 1; again = .false
      do x over bases
        near = x[1][3]; if near~items < deep then iterate; again = .true; n = near[deep][1]; v = near[deep][2]
        if pass = 1 then if met~hasIndex(n || "00"x || v) then iterate
        if list~items >= most | left <= 0 then do; todo[pass] = todo[pass] + 1; iterate; end
        f = x[2]~copy; f[n] = v; if e~sums~items > 0 then do; f = self~fit(f); if f[n] \= v then off = .true; end; self~add(f)
      end
    end
  end
  /* others, from a fixed series: the same request gives the same cases */
  if names~items > 0 then do 3 * most while list~items < most & left > 0
    f = .directory~new; do n over names; f[n] = vals[n][self~next(vals[n]~items)]; end; self~add(f)
  end
  if names~items = 0 then self~add(.directory~new)
  told = .set~new; do x over list; do i over x["because"]; told~put(i); end; end; quiet = .array~new
  do u over e~rules; if u~gives~items = 0 then iterate; m = meta[u~id]; if m == .nil then iterate; if u~from \== "" then if day < u~from then iterate; if u~until \== "" then if day > u~until then iterate; if \told~hasIndex(m["rule"]) & \quiet~hasItem(m["rule"]) then quiet~append(m["rule"]); end
  if quiet~items > 0 then notes~append("no case was found that is decided by:" quiet~makeString("L", ", "))
  if todo[1] > 0 then notes~append("not every limit is met: ask for more cases"); else if todo[2] > 0 then notes~append("each limit is met, but not for each rule that has it")
  if off then notes~append("for some limits of a count or a sum over rows no rows were found: the nearest are there")
  if long then notes~append("limits above 100 items in a list are left out")
  if questions~items > 0 then notes~append("answers stands for what a question would have answered; nothing was asked")

/* a number of 1 to n from a fixed series */
::method next private
  expose seed
  use strict arg n
  seed = (seed * 48271) // 2147483647; return seed // n + 1

/* values of a field: every one it can have, or each limit and what lies beside it */
::method valuesOf private
  expose e
  use strict arg n, f
  all = f~all; if all \== .nil then return all~copy
  a = .array~new; do u over e~rules; if u~limits~hasIndex(n) then do x over u~limits[n]; do y over self~beside(f, x); if \a~hasItem(y) then a~append(y); end; end; if u~scope~hasIndex(n) then do x over u~scope[n]~literals; do y over self~beside(f, x); if \a~hasItem(y) then a~append(y); end; end; end
  if f~type == "STRING" then a~append("any other text")
  if a~items = 0 then do; v = 0; if f~type == "DATE" then v = "20260101"; if f~min \== "" then v = f~min; else if f~max \== "" then v = f~max; a~append(v); end
  return a
/* a limit, and the next value on each side, as far as the field allows them */
::method beside private
  use strict arg f, x
  if f~type == "STRING" | f~type == "BOOLEAN" then return .array~of(x)
  if f~type == "DATE" then do; b = date("B", x, "S"); a = .array~of(x, date("S", b - 1, "B"), date("S", b + 1, "B")); end
  else do; s = 0.01; if f~whole then s = 1; a = .array~of(x, x - s, x + s); if f~whole then if \x~datatype("W") then a = .array~of(x~floor, x~ceiling); end
  out = .array~new
  do v over a; if f~min \== "" then if v < f~min then iterate; if f~max \== "" then if v > f~max then iterate; if f~type == "NUMBER" then v = v / 1; out~append(v); end
  return out

/* each row of each rule: the rule, what its tests ask for (field to values), and field and value
   for each limit it has. A rule in another language has its limits only */
::method rows private
  expose e names vals day
  out = .array~new
  do u over e~rules
    if u~gives~items = 0 then iterate
    if u~from \== "" then if day < u~from then iterate; if u~until \== "" then if day > u~until then iterate
    near = .array~new; later = .array~new; do n over names; f = e~fields[n]; if f~all == .nil then do; if u~limits~hasIndex(n) then do x over u~limits[n]; do y over self~beside(f, x); near~append(.array~of(n, y)); end; end; end; else if u~limits~hasIndex(n) then do y over f~all; later~append(.array~of(n, y)); end; end; near~appendAll(later)
    if u~language \== "DECISION-TABLE" | u~validation~status \== "VALID" then do; out~append(.array~of(u, .directory~new, near, .false)); iterate; end
    do row over u~validation~rows
      ask = .directory~new; can = .true
      do i = 1 to u~validation~inputs~items
        t = row["TESTS"][i]; n = u~validation~inputs[i]~name; if t~text == "-" | \vals~hasIndex(n) | t~others~items > 0 then iterate
        from = vals[n]; if ask~hasIndex(n) then from = ask[n]
        a = .array~new; do v over from; if t~matches(v, .directory~new) == 1 then a~append(v); end
        if a~items = 0 then do; can = .false; leave; end; ask[n] = a
      end
      if can then out~append(.array~of(u, ask, near, .true))
    end
  end
  return out

/* a case that this row decides: its own fields as it asks, first at a limit of its own. A rule
   that has beaten this one is remembered, and the next request is made so that none of those
   applies: that costs little, and a decision is asked for only then */
::method decisive private
  expose judge names vals day left e known won apply
  use strict arg r, tries, any = .true
  won = .true; id = r[1]~id; if any & tries < 10 then if known~hasIndex(id) then return known[id]      /* little work left: a request heard before does */
  first = .nil; own = .directory~new; may = .directory~new; rivals = .array~new; beaten = .set~new; stuck = 0
  do n over names
    may[n] = vals[n]; if r[2]~hasIndex(n) then may[n] = r[2][n]; else if r[1]~scope~hasIndex(n) then do; a = .array~new; do v over vals[n]; if r[1]~scope[n]~matches(v, .directory~new) == 1 then a~append(v); end; if a~items > 0 then may[n] = a; end
    if r[2]~hasIndex(n) then do; a = .array~new; do v over r[3]; if v[1] == n then if r[2][n]~hasItem(v[2]) then a~append(v[2]); end; if a~items > 0 then own[n] = a; end
  end
  do t = 1 to tries while left > 0 & stuck < 8
    f = .directory~new; do n over names; from = may[n]; if t <= tries % 2 & own~hasIndex(n) then from = own[n]; f[n] = from[self~next(from~items)]; end
    free = .false
    do 30 until free
      free = .true
      do z over rivals
        if \self~applies(z, f) then iterate; free = .false; a = .array~new
        do n over names; if \z~hasIndex(n) then iterate; do v over may[n]; if \z[n]~hasIndex(v) then a~append(.array~of(n, v)); end; end
        if a~items = 0 then do; won = .false; if first == .nil then first = f; return first; end      /* wherever this row holds, that one does */
        a = a[self~next(a~items)]; f[a[1]] = a[2]; leave
      end
    end
    if \free then do; stuck = stuck + 1; if first \== .nil then iterate; end
    if first == .nil then first = f
    f = self~fit(f); judge~request(f, day); left = left - 1; new = .array~new
    do o over r[1]~gives; y = judge~output(o); if y["status"] == "VALUE" & y["winners"]~hasItem(id) then return f; do i over y["winners"]; if y["status"] == "VALUE" & \known~hasIndex(i) then known[i] = f; if i \== id then new~append(i); end; end
    if new~items = 0 then new = apply~allIndexes~sort
    do i over new; if i == id | beaten~hasIndex(i) | \apply~hasIndex(i) then iterate; do z over apply[i]; if self~applies(z, f) then do; beaten~put(i); rivals~appendAll(apply[i]); leave; end; end; end
  end
  won = .false; return first
/* does a row apply to a request, by the values it asks for? */
::method applies private
  use strict arg z, f
  do n over z~allIndexes; if \z[n]~hasIndex(f[n]) then return .false; end; return .true
/* rule -> its rows, each as field -> the set of values it asks for */
::method appliesTo private
  use strict arg rows
  d = .directory~new
  do r over rows; if \r[4] then iterate; z = .directory~new; do n over r[2]~allIndexes; z[n] = .set~new~~putAll(r[2][n]); end; if \d~hasIndex(r[1]~id) then d[r[1]~id] = .array~new; d[r[1]~id]~append(z); end
  return d

/* a case, when it is a new one: parameters, answers, result, open, because */
::method add private
  expose list seen e judge day questions meta left names met lists long
  use strict arg f
  f = self~fit(f); do l over e~counts~allItems; if f~hasIndex(l) then if f[l] > 100 then do; long = .true; return; end; end
  key = ""; do n over names; key = key || f[n] || "00"x; end; if seen~hasIndex(key) then return; seen~put(key); left = left - 1; do n over names; met~put(n || "00"x || f[n]); end
  x = .directory~new; x["parameters"] = .directory~new; x["result"] = .directory~new; x["because"] = .array~new; x["open"] = .array~new
  do n over f~allIndexes; v = .RulesSay~value(e~fields[n], f[n]); if questions~hasIndex(n) then do; if x["answers"] == .nil then x["answers"] = .directory~new; x["answers"][n] = v; end; else x["parameters"][n] = v; end
  if lists~items > 0 then x["parameters"] = self~withLists(x["parameters"])
  judge~request(f, day)
  do o over e~outputs
    y = judge~output(o); s = y["status"]; v = .nil
    if s == "VALUE" then do; v = y["value"]; if v~isA(.RulesList) then v = v~items; v = .RulesSay~value(e~output[o], v); end
    if s == "GAP" & e~otherwise~hasIndex(o) then v = .RulesSay~value(e~output[o], e~otherwise[o])
    if v \== .nil then x["result"][o] = v
    else do; z = .directory~new; z["result"] = o; if s == "GAP" then z["why"] = "no rule covers it"; else z["why"] = "the rules do not agree or fail:" y["note"]; x["open"]~append(z); end
    do i over y["winners"]; m = meta[i]; if m == .nil then iterate; if \x["because"]~hasItem(m["rule"]) then x["because"]~append(m["rule"]); end
  end
  list~append(x)

/* values for the items of a list that go together with their number */
::method fit private
  expose e makers left
  use strict arg f
  if e~sums~items > 0 then do
    f = f~copy; left = left - e~fields~items % 8      /* the work grows with the numbers from rows, also when nothing new comes of it */
    do l over e~sums~allIndexes~sort
      if f~hasIndex(l) then do; t = .directory~new; e~spread(l, f[l], t); same = .true; do n over t~allIndexes; if t[n] \= f[n] then same = .false; end; if same then iterate; end
      g = .directory~new; do s over e~sums[l]; if f~hasIndex(s[1]) then g[s[1]] = .array~of(.array~of(f[s[1]], f[s[1]], .true, .true)); end
      if \makers~hasIndex(l) then makers[l] = .RulesRowMaker~new(e~fields[l], e~sums[l], 3000); rows_ = makers[l]~make(g); if rows_ == .nil then rows_ = makers[l]~last
      f[l] = rows_; e~spread(l, rows_, f)
    end
  end
  if e~counts~items = 0 then return f
  f = f~copy
  do l over e~counts~allIndexes~sort
    n = e~counts[l]; if \f~hasIndex(n) then iterate; yes = .array~new; do p over e~parts[l]; if f~hasIndex(p[1]) then if f[p[1]] == "true" then yes~append(p[1]); end
    do while yes~items > f[n]; f[yes[yes~items]] = "false"; yes~delete(yes~items); end
    if yes~items = 0 & f[n] > 0 then if e~spare(l, 1)~items = 0 then do; if e~parts[l]~items = 0 then f[n] = 0; else f[e~parts[l][1][1]] = "true"; end
  end
  return f
/* the items as lists. Old code may look at the order or at the number of items, so some lists are
   turned round and some have an item that no rule speaks of: neither changes the decision */
::method withLists private
  expose e lists
  use strict arg p
  out = e~gathered(p)
  do n over lists
    if \out~hasIndex(n) then out[n] = .array~new; a = out[n]; f = e~fields[n]; used = .array~new; if e~parts~hasIndex(n) then do y over e~parts[n]; used~append(y[2]); end
    if self~next(3) = 1 & \e~counts~hasIndex(n) & f~type \== "ROWS" then do
      if f~values \== .nil then can = f~values; else select; when f~type == "STRING" then can = .array~of("an item that no rule names"); when f~type == "BOOLEAN" then can = .array~new; when f~type == "DATE" then can = .array~of("20260203", "20260204"); otherwise do; can = .array~new; lo = 0; if f~min \== "" then lo = f~min~ceiling; else if f~max \== "" then lo = f~max~floor - used~items - 1; do k = lo to lo + used~items; if f~max \== "" then if k > f~max then leave; can~append(k); end; end; end
      do v over can; if used~hasItem(v) then iterate; if f~type == "NUMBER" then do; twice = .false; do u over used; if u = v then twice = .true; end; if twice then iterate; end; a~append(.RulesSay~value(f, v)); leave; end
    end
    if a~items > 1 & self~next(2) = 1 then do; b = .array~new; do k = a~items to 1 by -1; b~append(a[k]); end; out[n] = b; end
  end
  return out

/* the program with the cases in it. The customer's old rule goes into one function */
::class RulesOldCode public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-24"
::method program class
  use strict arg name, language, m, asOf
  nl = "0A"x; r = .directory~new; o = m~outputs[1]; one = m~outputs~items = 1; lines = .array~new; do x over m~list; lines~append(.RulesSay~json(x)); end
  p = .array~new; if m~list~items > 0 then p = m~list[1]["parameters"]~allIndexes~sort; k = p~makeString("L", ", "); if k == "" then k = "none"
  back = "Return" o || "."; if \one then back = "Return all of:" m~outputs~makeString("L", ", ") || "."
  about = .array~of("Does the old code decide what" name "decides? Rules as of" asOf || "," m~list~items "cases.", "Put the old code into old(), then run this file. It needs no key and no network.", "It holds what the rules say: do not publish it.", "Made by rules.examples, oorexx_cornerman_rules" self~module_version || ".")
  select case language
    when "python" then do
      c = "#" about~makeString("L", nl || "# ") || nl || "import json" || nl || nl || nl || "def old(p):" || nl || "    #" k || ": p[""name""]." back || nl
      if one then c = c || "    raise NotImplementedError(""put the old code here"")" || nl; else c = c || "    # As a dict: {" || .RulesSay~quoted(o) || ": ...}" || nl || "    raise NotImplementedError(""put the old code here"")" || nl
      c = c || nl || nl || "CASES = [json.loads(x) for x in (" || nl; do l over lines; c = c || "    " || .RulesSay~quoted(l) || "," || nl; end; c = c || ")]" || nl
      c = c || self~text("PYTHON")~changeStr("@ONE@", .RulesSay~quoted(o)~copies(one))~changeStr("@NONE@", "None"~copies(\one)); r["file"] = "compare_old.py"; run = "python3 compare_old.py"
    end
    when "javascript" then do
      c = "//" about~makeString("L", nl || "// ") || nl || nl || "function old(p) {" || nl || "  //" k || ": p.name." back || nl; if \one then c = c || "  // As an object: { " || .RulesSay~quoted(o) || ": ... }" || nl
      c = c || "  throw new Error(""put the old code here"");" || nl || "}" || nl || nl || "const CASES = [" || nl; do l over lines; c = c || "  JSON.parse(" || .RulesSay~quoted(l)~changeStr("E280A8"x, "\u2028")~changeStr("E280A9"x, "\u2029") || ")," || nl; end; c = c || "];" || nl
      c = c || self~text("JAVASCRIPT")~changeStr("@ONE@", .RulesSay~quoted(o)~copies(one))~changeStr("@NONE@", "null"~copies(\one)); r["file"] = "compare_old.mjs"; run = "node compare_old.mjs"
    end
    when "php" then do
      c = "<?php" || nl || "//" about~makeString("L", nl || "// ")~changeStr("?>", "? >") || nl || nl || "function old($p) {" || nl || "  //" k || ": $p['name']." back || nl; if \one then c = c || "  // As an array: ['" || o || "' => ...]" || nl
      c = c || "  throw new Exception('put the old code here');" || nl || "}" || nl || nl || "$cases = [" || nl; do l over lines; c = c || "  json_decode('" || l~changeStr("\", "\\")~changeStr("'", "\'") || "', true)," || nl; end; c = c || "];" || nl
      c = c || self~text("PHP")~changeStr("@ONE@", ("'" || o || "'")~copies(one))~changeStr("@NONE@", "null"~copies(\one)); r["file"] = "compare_old.php"; run = "php compare_old.php"
    end
    otherwise do
      c = "/*" about~makeString("L", nl || " * ") "*/" || nl || "cases = .array~new" || nl; do l over lines; c = c || "cases~append('" || l~changeStr("'", "''") || "')" || nl; end
      c = c || self~text("OOREXX")~changeStr("@ONE@", o~copies(one)) || nl || "/*" k || ": p[""name""]." back
      if \one then c = c || " As a directory."; c = c "*/" || nl || "::routine old" || nl || "  use strict arg p" || nl || "  raise syntax 88.900 array(""put the old code here"")" || nl || nl || "::requires ""json.cls""" || nl; r["file"] = "compare_old.rex"; run = "rexx compare_old.rex"
    end
  end
  r["code"] = c; r["where"] = "beside the old code. Put that into old() and run:" run; return r
::method text class private
  use strict arg n
  return .resources[n]~makeString("L", "0A"x) || "0A"x

::resource python end "::END-PY"


def same(a, b):
    if isinstance(a, bool) or isinstance(b, bool):
        return a is b
    try:
        return abs(float(a) - float(b)) < 1e-9 if not isinstance(b, str) else str(a) == b
    except (TypeError, ValueError):
        return a == b


def main():
    one, wrong, silent = @ONE@@NONE@, 0, 0
    for case in CASES:
        try:
            got = old({**case["parameters"], **case.get("answers", {})})
        except Exception as e:
            for x in case["open"]:
                silent += 1
                print("NOT DECIDED %s: %s: %s; the old code stopped: %s: %s" % (json.dumps(case["parameters"]), x["result"], x["why"], type(e).__name__, e))
            if case["result"]:
                wrong += 1
                print("DIFFERENT %s: the old code stopped: %s: %s" % (json.dumps(case["parameters"]), type(e).__name__, e))
            continue
        got = {one: got} if one else (got if isinstance(got, dict) else {})
        for x in case["open"]:
            silent += 1
            print("NOT DECIDED %s: %s: %s; the old code says %r" % (json.dumps(case["parameters"]), x["result"], x["why"], got.get(x["result"])))
        for name, want in case["result"].items():
            if not same(got.get(name), want):
                wrong += 1
                print("DIFFERENT %s: %s: the old code says %r, the rules say %r (%s)" % (json.dumps(case["parameters"]), name, got.get(name), want, ", ".join(case["because"]) or "no rule spoke"))
    print("%d cases, %d different, %d not decided by the rules" % (len(CASES), wrong, silent))
    if silent:
        print("Look at what is not decided: what the old code says there may be a rule that is missing.")
    return 1 if wrong else 2 if silent else 0


raise SystemExit(main())
::END-PY
::resource javascript end "::END-JS"

const same = (a, b) => (typeof b === "number" && typeof a === "number" ? Math.abs(a - b) < 1e-9 : JSON.stringify(a) === JSON.stringify(b));
const one = @ONE@@NONE@;
let wrong = 0, silent = 0;
for (const c of CASES) {
  const at = JSON.stringify(c.parameters);
  const open = (said) => { for (const x of c.open) { silent++; console.log(`NOT DECIDED ${at}: ${x.result}: ${x.why}; the old code ${said(x.result)}`); } };
  let got;
  try { got = await old({ ...c.parameters, ...(c.answers || {}) }); }
  catch (e) {
    open(() => `stopped: ${e && e.message}`);
    if (Object.keys(c.result).length) { wrong++; console.log(`DIFFERENT ${at}: the old code stopped: ${e && e.message}`); }
    continue;
  }
  got = one ? { [one]: got } : (got || {});
  open((name) => `says ${JSON.stringify(got[name])}`);
  for (const [name, want] of Object.entries(c.result)) if (!same(got[name], want)) {
    wrong++; console.log(`DIFFERENT ${at}: ${name}: the old code says ${JSON.stringify(got[name])}, the rules say ${JSON.stringify(want)} (${c.because.join(", ") || "no rule spoke"})`);
  }
}
console.log(`${CASES.length} cases, ${wrong} different, ${silent} not decided by the rules`);
if (silent) console.log("Look at what is not decided: what the old code says there may be a rule that is missing.");
process.exitCode = wrong > 0 ? 1 : silent > 0 ? 2 : 0;
::END-JS
::resource php end "::END-PHP"

function same($a, $b) {
  if ((is_int($a) || is_float($a)) && (is_int($b) || is_float($b))) return abs($a - $b) < 1e-9;
  return $a === $b;
}
$one = @ONE@@NONE@; $wrong = 0; $silent = 0;
foreach ($cases as $c) {
  $at = json_encode($c['parameters'], JSON_UNESCAPED_UNICODE);
  try { $got = old(array_merge($c['parameters'], $c['answers'] ?? [])); }
  catch (Throwable $e) {
    foreach ($c['open'] as $x) { $silent++; echo "NOT DECIDED $at: {$x['result']}: {$x['why']}; the old code stopped: " . $e->getMessage() . "\n"; }
    if ($c['result']) { $wrong++; echo "DIFFERENT $at: the old code stopped: " . $e->getMessage() . "\n"; }
    continue;
  }
  if ($one !== null) $got = [$one => $got];
  foreach ($c['open'] as $x) { $silent++; echo "NOT DECIDED $at: {$x['result']}: {$x['why']}; the old code says " . json_encode($got[$x['result']] ?? null) . "\n"; }
  foreach ($c['result'] as $name => $want) if (!same($got[$name] ?? null, $want)) {
    $wrong++; echo "DIFFERENT $at: $name: the old code says " . json_encode($got[$name] ?? null) . ", the rules say " . json_encode($want) . " (" . (implode(', ', $c['because']) ?: 'no rule spoke') . ")\n";
  }
}
echo count($cases) . " cases, $wrong different, $silent not decided by the rules\n";
if ($silent) echo "Look at what is not decided: what the old code says there may be a rule that is missing.\n";
exit($wrong > 0 ? 1 : ($silent > 0 ? 2 : 0));
::END-PHP
::resource oorexx end "::END-RX"
one = "@ONE@"; wrong = 0; silent = 0
do text over cases
  c = .json~new~fromJson(text); at = .json~new~toJson(c["parameters"])~changeStr("0D"x, "")~changeStr("0A"x, "")
  p = c["parameters"]; if c["answers"] \== .nil then p = p~union(c["answers"])
  a = answer(p); got = a[2]; if a[1] == "stopped" then do
    do x over c["open"]; silent += 1; say "NOT DECIDED" at || ":" x["result"] || ":" x["why"] || "; the old code stopped:" got; end
    if c["result"]~items > 0 then do; wrong += 1; say "DIFFERENT" at || ": the old code stopped:" got; end
    iterate
  end
  if one \== "" then do; d = .directory~new; d[one] = got; got = d; end
  do x over c["open"]; silent += 1; say "NOT DECIDED" at || ":" x["result"] || ":" x["why"] || "; the old code says" shown(got[x["result"]]); end
  why = c["because"]~makeString("L", ", "); if why == "" then why = "no rule spoke"
  do name over c["result"]~allIndexes~sort
    a = got[name]; b = c["result"][name]
    if \same(a, b) then do; wrong += 1; say "DIFFERENT" at || ":" name || ": the old code says" shown(a) || ", the rules say" shown(b) "(" || why || ")"; end
  end
end
say cases~items "cases," wrong "different," silent "not decided by the rules"
if silent > 0 then say "Look at what is not decided: what the old code says there may be a rule that is missing."
if wrong > 0 then exit 1
if silent > 0 then exit 2
exit 0
::routine answer
  use strict arg p
  signal on syntax
  return .array~of("answered", old(p))
syntax:
  return .array~of("stopped", condition("O")~message)
::routine same
  use strict arg a, b
  if a == .nil | b == .nil then return a == b
  if b~isA(.JSONBoolean) then return a~string == b~string | (a~string == "true") = b~value & wordpos(a~string, "true false") > 0
  if a~isA(.Array) & b~isA(.Array) then do; if a~items \= b~items then return .false; do i = 1 to a~items; if \same(a[i], b[i]) then return .false; end; return .true; end
  if a~string~datatype("N") & b~string~datatype("N") & \b~isA(.JsonString) then return a = b
  return a~string == b~string
::routine shown
  use strict arg v
  if v == .nil then return "nothing"
  if v~isA(.JSONBoolean) then do; if v~value then return "true"; return "false"; end
  if v~isA(.Array) then return v~makeString("L", ", ")
  return v~string
::END-RX
