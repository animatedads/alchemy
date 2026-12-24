/* RepairCSharp.cls -- check and fix the C# an LLM got wrong, and prove it.
 *
 *  Architecture: Tom Dyer (the same for C# as for Java: wrong casts, casing
 *    slips, LLMs that thought they were writing another language; ask what is
 *    legal instead of remembering it).
 *  Code: Claude (Opus 5.6), 2026-12-24, on the design of RepairJava.cls
 *    (oorexx_slam_java v0.1, same author).
 *  Judge: Roslyn, in process (CsOracle.cls). The code is never run.
 *
 *  CSharpRepair~new([oracle])~repair(text) -> Directory, the shape of
 *  JavaRepair's and JclRepair's: text, edits (code, line, what), hang_on,
 *  valid, warnings, shape; partial (when REFUSED); suggested (when a warning
 *  says what was probably meant: the text with those forms in, compiled).
 *    work: operation, bytes, checks (times the compiler was asked), outcome.
 *    hang_on: "" | AMBIGUOUS | INCOMPLETE | UNCHECKED | REFUSED
 *    shape: unit, members (methods without a class) or statements.
 *  ~check(text) -> "" or the first error.
 *  ~legal(type, name) -> legal, matches, nearest.
 *
 *  RULES
 *  - Code that compiles is never edited, except a cast or a loop that fails
 *    every time it runs (CsTraps.cls).
 *  - A candidate fix is kept only if the compiler then no longer reports
 *    that fault and reports nothing new on the text just written.
 *  - Names come from the compiler's own view of the type.
 */
::requires "CsOracle.cls"
::requires "CsNames.cls"
::requires "CsOtherLanguage.cls"
::requires "CsProposals.cls"
::requires "CsTraps.cls"

::class CSharpRepair public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::attribute oracle get
::method init
  expose oracle
  use strict arg oracle = (.CsOracle~new)
::method repair
  expose oracle
  use strict arg text
  before = oracle~checks
  r = .CsFixer~new(text, oracle)~run
  /* what it took: counts that come out the same every time, no clock */
  w = .directory~new
  w["operation"] = "csharp.repair"; w["bytes"] = text~length; w["checks"] = oracle~checks - before
  w["outcome"] = r["hang_on"]
  r["work"] = w
  return r
::method check
  expose oracle
  use strict arg text
  v = .CsFixer~new(text, oracle)~look(text)
  if v["errors"]~items = 0 then return ""
  d = v["errors"][1]
  return "line" v["lex"]~lineOf(d["pos"]) || ":" d["code"] .CsFixer~brief(d)
::method legal
  expose oracle
  use strict arg type, name
  out = .directory~new
  out["type"] = type; out["name"] = name; out["known"] = .false
  all = .array~new
  asked = .array~of(type)
  if type~pos("<") = 0 then asked = .array~of(type, type || "<object>", type || "<object, object>")
  do one over asked                       /* List alone is List<object> */
    r = oracle~check("class S { void F(" || one "x) { _ = x.a; } }", .true)
    known = .true
    do e over r~errors; if wordpos(e["code"], "CS0305 CS0308 CS0246") > 0 then known = .false; end
    if \known then iterate
    m = r~members(("class S { void F(" || one "x) { _ = x")~length + 2)
    if m["members"]~items = 0 then iterate
    all~appendAll(m["members"]); out["type"] = one; out["known"] = .true
    leave
  end
  t = "class S { void F() { _ = " || out["type"] || ".a; } }"
  all~appendAll(oracle~check(t, .true)~members(t~pos(".a;") + 1)["members"])
  if all~items > 0 then out["known"] = .true
  hits = .array~new; names = .set~new
  do x over all
    names~put(x["name"])
    if x["name"] == name then hits~append(x["kind"])
  end
  out["matches"] = hits; out["legal"] = hits~items > 0
  out["nearest"] = .CsNames~nearest(name, names)
  return out

::routine unseenWhy
  use strict arg code
  if wordpos(code, "CS0246 CS0103 CS0234 CS0115") > 0 then return " (not in this source or the .NET libraries)"
  if code == "CS1069" then return " (a package reference away)"
  return " (either a fault, or settled by a file or package that is not here)"

::class CsEdit public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::method make class
  use strict arg code, line, what
  d = .directory~new
  d["code"] = code; d["line"] = line; d["what"] = what
  return d

::class CsFixer public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"

::method init
  expose original oracle edits hang shape warnings dead pythonic stopped suggested usings
  use strict arg original, oracle
  edits = .array~new; warnings = .array~new; dead = .set~new
  hang = ""; shape = ""; pythonic = .false; stopped = .false; suggested = ""
  usings = oracle~implicit

::method run
  expose original oracle edits hang shape warnings stopped pythonic suggested usings
  out = .directory~new
  out["edits"] = edits; out["warnings"] = warnings
  text = self~unfence(original)
  v = self~look(text)
  if v["errors"]~items > 0 then do
    reader = .CsOtherLanguage~new(v["text"], v["parse"], self)
    text = reader~run
    pythonic = reader~isPython; stopped = reader~stopped
    if text \== v["text"] then shape = ""
    if stopped then do
      out["shape"] = shape; out["text"] = original; out["partial"] = text
      out["hang_on"] = "REFUSED"; out["valid"] = 0
      return out
    end
    v = self~leftOver(self~solve(text))
  end
  out["shape"] = shape
  if v["errors"]~items > 0 then do
    do d over v["errors"]
      edits~append(.CsEdit~make("NO_FIX", v["lex"]~lineOf(d["pos"]), self~explain(d, v)))
    end
    self~context(v)
    out["text"] = original; out["partial"] = v["text"]
    out["hang_on"] = "REFUSED"; out["valid"] = 0
    return out
  end
  v = self~traps(v)
  self~context(v)
  if usings, v["context"]~items = 0 then self~implicitUsings(v)
  if suggested \== "" then out["suggested"] = suggested
  out["text"] = v["text"]
  out["valid"] = edits~items = 0
  if hang == "" & v["context"]~items > 0 then hang = "UNCHECKED"
  if hang == "UNCHECKED" then out["valid"] = 0
  out["hang_on"] = hang
  return out

/* right in a project of today, not in one without implicit usings: say so */
::method implicitUsings private
  expose oracle warnings shape
  use strict arg v
  r = oracle~check(self~wrapped(v["text"], v["lex"], shape)[1], .false)
  need = .set~new
  do d over r~errors
    if wordpos(d["code"], "CS0246 CS0103 CS1061") = 0 then iterate
    parse value d["msg"] with "'" n "'"
    if d["code"] == "CS1061" then do; need~put("System.Linq"); iterate; end
    p = n~pos("<"); if p > 0 then n = n~left(p - 1)
    do t over oracle~types(n)
      ns = t~left(t~lastPos(".") - 1)
      if wordpos(ns, "System System.IO System.Linq System.Collections.Generic System.Net.Http System.Threading System.Threading.Tasks") > 0 then need~put(ns)
    end
  end
  if need~items = 0 then return
  l = need~allItems~sort~makeString("L", "; using ")
  warnings~append(.CsEdit~make("IMPLICIT_USINGS", 1, "right where the project has implicit usings (the default since .NET 6); elsewhere it needs: using" l || ";"))

::method context private
  expose warnings
  use strict arg v
  seen = .set~new
  do d over v["context"]
    b = self~class~brief(d)
    if seen~hasIndex(b) then iterate
    seen~put(b)
    warnings~append(.CsEdit~make("UNCHECKED", v["lex"]~lineOf(d["pos"]), b || unseenWhy(d["code"])))
  end
  if v["context"]~items = 0 then return
  T = v["lex"]~tokens
  do i = 1 to T~items - 1
    if T[i + 1]~v \== "(" | T[i]~k \== "id" then iterate
    if wordpos(T[i]~v, "print len str range input isinstance sorted sum println") = 0 then iterate
    if i > 1 then if T[i - 1]~v == "." | (T[i - 1]~k == "id" & T[i - 1]~v \== "return") then iterate
    if seen~hasIndex(T[i]~v) then iterate
    seen~put(T[i]~v)
    warnings~append(.CsEdit~make("UNCHECKED", v["lex"]~lineOf(T[i]~s), T[i]~v || "() is not C#'s own, and could not be judged here because of the unknown names"))
  end

::method note
  expose edits hang
  use strict arg code, line, what, f = ""
  edits~append(.CsEdit~make(code, line, what))
  if f == "A" then hang = "AMBIGUOUS"
  if f == "I" & hang == "" then hang = "INCOMPLETE"

::method unfence private
  expose warnings
  use strict arg t
  nl = "0a"x
  t = t~changeStr("0d0a"x, nl)
  lines = t~makeArray(nl)
  open = 0; best = 0; close = 0; blocks = 0; right = .false
  do i = 1 to lines~items
    l = lines[i]~strip
    if l~left(3) \== "```" then iterate
    if open = 0 then do
      open = i; blocks = blocks + 1
      tag = l~substr(4)~strip~lower
      mine = wordpos(tag, "csharp cs c#") > 0
      if best = 0 | (mine & \right) then do; best = i; right = mine; close = 0; end
    end
    else do
      if best = open then close = i
      open = 0
    end
  end
  if best = 0 then return t
  if close = 0 then close = lines~items + 1
  self~note("FENCE_REMOVED", best, "the code taken out of its fence")
  if blocks > 1 then warnings~append(.CsEdit~make("OTHER_BLOCKS", best, "the text holds" blocks "code blocks; one was read"))
  code = ""
  do i = best + 1 to close - 1; code = code || lines[i] || nl; end
  return code

/* ---- the compiler's view: text, lex, errors, context, parse, report ---- */
::method look
  expose shape
  use strict arg text
  lex = .CsLex~new(text)
  if shape == "" then do
    shape = self~class~shapeOf(lex)
    if shape \== "unit" then do
      v = self~lookAs(text, lex, shape)
      if v["parse"] = 0 & v["errors"]~items = 0 then return v
      other = "members"
      if shape == "members" then other = "statements"
      w = self~lookAs(text, lex, other)
      if w["parse"] < v["parse"] | (w["parse"] = 0 & w["errors"]~items = 0) then do; shape = other; return w; end
      return v
    end
  end
  return self~lookAs(text, lex, shape)

/* the text as the compiler is given it: text, head, length put in front */
::method wrapped private
  use strict arg text, lex, shp
  if shp \== "members" then return .array~of(text, 0, 0)
  head = self~class~headEnd(lex)
  pre = "class Slam__Fragment {"
  return .array~of(text~left(head) || pre || text~substr(head + 1) || "0a"x || "}", head, pre~length)

::method lookAs private
  expose oracle usings
  use strict arg text, lex, shp
  parse value 0 with head pre .
  w = self~wrapped(text, lex, shp)
  head = w[2]; pre = w[3]
  rep = oracle~check(w[1], usings)
  v = .directory~new
  v["text"] = text; v["lex"] = lex; v["report"] = rep; v["head"] = head; v["pre"] = pre; v["shape"] = shp
  errs = .array~new; ctx = .array~new; asked = .directory~new
  last = text~length + 1
  known = .nil
  do d over rep~errors
    if pre > 0 then do k over .array~of("s", "e", "pos")
      if d[k] > head + pre then d[k] = d[k] - pre
      else if d[k] > head then d[k] = head + 1
      d[k] = min(d[k], last)
    end
    d["key"] = d["code"] d["msg"]
    if rep~parseErrors = 0 then do
      if self~returned(d, shp, lex) then iterate
      if known == .nil then known = self~surroundings(lex)
      ask = d["key"] || text~substr(d["s"], d["e"] - d["s"] + 1)
      if \asked~hasIndex(ask) then asked[ask] = self~unseen(d, shp, known, lex, rep)
      if asked[ask] then do; ctx~append(d); iterate; end
    end
    errs~append(d)
  end
  /* an error about a type nobody here can see says nothing about this text */
  if ctx~items > 0 & errs~items > 0 then do
    names = .set~new
    do d over ctx
      if d["code"] \== "CS0246" then iterate
      parse value d["msg"] with "'" n "'"
      p = n~pos("<"); if p > 0 then n = n~left(p - 1)
      if n~length > 1 then names~put(n)
    end
    left = .array~new
    do d over errs
      hit = .false
      if wordpos(d["code"], "CS0246 CS0103") = 0 then do t over .CsLex~new(d["msg"]~changeStr("'", " "))~tokens
        if t~k == "id" then if names~hasIndex(t~v) then do; hit = .true; leave; end
      end
      if hit then ctx~append(d)
      else left~append(d)
    end
    errs = left
  end
  v["errors"] = errs; v["context"] = ctx; v["parse"] = rep~parseErrors
  return v

/* a return with a value in bare statements belongs to a method not shown */
::method returned private
  use strict arg d, shp, lex
  if shp \== "statements" | wordpos(d["code"], "CS0029 CS0266 CS0127 CS0126") = 0 then return .false
  i = lex~indexAt(d["s"])
  T = lex~tokens
  if i > T~items then return .false
  if T[i]~v \== "return" then do
    i = i - 1
    if i < 1 then return .false
    if T[i]~v \== "return" then return .false
    e = lex~indexAt(d["e"])                      /* all that is returned, not a part of it */
    if e <= T~items then if T[e]~v \== ";" then return .false
  end
  /* inside a function that is shown, the function's own type decides */
  depth = 0
  do j = i - 1 to 2 by -1
    if T[j]~v == "}" then depth = depth + 1
    if T[j]~v \== "{" then iterate
    if depth > 0 then do; depth = depth - 1; iterate; end
    if T[j - 1]~v == "=>" then return .false
    if T[j - 1]~v \== ")" then iterate
    o = lex~match(j - 1)
    if o < 3 then iterate
    if T[o - 1]~k == "id" & \.CsWords~keyword(T[o - 1]~v) then return .false
  end
  return .true

/* what the source declares and leans on */
::method surroundings private
  expose oracle
  use strict arg lex
  k = .directory~new
  k["base"] = .false; k["types"] = .set~new
  T = lex~tokens
  do j = 1 to T~items - 1
    if wordpos(T[j]~v, "class interface enum record struct") > 0 & T[j + 1]~k == "id" then k["types"]~put(T[j + 1]~v)
    if T[j]~v == "partial" then k["base"] = .true
  end
  do j = 1 to T~items - 2
    if wordpos(T[j]~v, "class record struct interface") = 0 then iterate
    m = j + 2
    do while m <= T~items
      if wordpos(T[m]~v, "{ ;") > 0 then leave
      if T[m]~k == "id" & \.CsWords~keyword(T[m]~v) & T[m - 1]~v \== "." then if \k["types"]~hasIndex(T[m]~v) then if T[m]~v~length > 1 & oracle~typesCaseless(T[m]~v)~items = 0 & T[m]~v \== "where" then k["base"] = .true
      m = m + 1
    end
  end
  return k

/* could only something outside this source settle it? */
::method unseen private
  expose oracle
  use strict arg d, shp, known, lex, rep
  c = d["code"]
  parse value d["msg"] with "'" n "'"
  p = n~pos("<"); if p > 0 then n = n~left(p - 1)
  if c == "CS1069" then return .true          /* in a package of its own now */
  if c == "CS8795" then return .true          /* the other half of a partial method, often generated */
  select case c
    when "CS0246" then do
      if wordpos(n, "let val") > 0 then return .false
      if self~inUsing(lex, d["s"]) then return n~upper \== "SYSTEM" & \(n~lower == "java" | n~lower == "javax")
      if .CsNames~typeAlias(n) \== "" | .CsNames~lookup("VALUE", n) \== "" then return .false
      if .CsWords~keyword(n~lower) then return .false
      if self~caselessIn(known["types"], n) then return .false
      if n~right(9) == "Attribute" then return oracle~typesCaseless(n)~items = 0
      return oracle~typesCaseless(n)~items = 0
    end
    when "CS0234" then do
      /* The type or namespace name 'X' does not exist in the namespace 'N' */
      parse value d["msg"] with "'" n "'" . "namespace '" ns "'"
      if ns~word(1)~left(9) == "Microsoft" then return .true
      root = ns~makeArray(".")[1]
      if root \== "System" & root~lower \== "system" & root~lower \== "java" then return .true
      return self~nearSpace(ns, n) == "" & oracle~typesCaseless(n)~items = 0 & .CsNames~lookup("STATIC", ns || "." || n) == ""
    end
    when "CS0103" then do
      i = lex~indexAt(d["s"])
      if i < lex~tokens~items then if lex~tokens[i + 1]~v == "->" then return .false
      if .CsNames~lookup("VALUE", n) \== "" | .CsNames~lookup("FREE", n) \== "" | .CsNames~typeAlias(n) \== "" then return .false
      if self~elsewhere(lex, d) then do
        if self~caselessIn(known["types"], n) then return .false
        if wordpos(n, "Arrays Collections Objects") > 0 then return .false
        return oracle~typesCaseless(n)~items = 0
      end
      if shp == "unit" & \known["base"] then return .false
      do t over lex~tokens
        if t~k \== "id" | t~v == n then iterate
        if .CsNames~folded(t~v) == .CsNames~folded(n) then do
          if known["base"] & n~left(1) == "_" then iterate
          if known["base"] & n~left(1)~datatype("U") & t~v~left(1)~datatype("L") then iterate
          return .false
        end
        if self~slip(n, t~v) then return .false
      end
      if self~assigned(lex, n) then return .false
      do t over oracle~typesCaseless(n)
        if t~left(7) == "System." & t~countStr(".") = 1 then return .false
      end
      return .true
    end
    when "CS0266", "CS0029" then do
      /* a class of this text with a base nobody here can see */
      if \known["base"] then return .false
      parse value d["msg"] with "type '" from "' to '" to "'"
      return known["types"]~hasIndex(from~substr(from~lastPos(".") + 1)) | known["types"]~hasIndex(to~substr(to~lastPos(".") + 1))
    end
    when "CS1503" then do
      /* F(x) with an unseen base class: it may have another F */
      if \known["base"] then return .false
      i = lex~indexAt(d["s"]); T = lex~tokens; depth = 0
      do j = i - 1 to 3 by -1
        if T[j]~v == ")" then depth = depth + 1
        if wordpos(T[j]~v, "; { }") > 0 then return .false
        if T[j]~v == "(" then do
          if depth = 0 then return T[j - 1]~k == "id" & T[j - 2]~v \== "." & T[j - 2]~v \== "new"
          depth = depth - 1
        end
      end
      return .false
    end
    when "CS0115", "CS1061", "CS0117", "CS1729", "CS7036", "CS1501" then do
      if \known["base"] then return .false
      if c == "CS0115" then return .true
      parse value d["msg"] with "'" owner "'"
      return known["types"]~hasIndex(owner)
    end
    otherwise return .false
  end

::method caselessIn private
  use strict arg names, n
  do t over names
    if t \== n & .CsNames~folded(t) == .CsNames~folded(n) then return .true
  end
  return .false

/* the namespace probably meant by ns.n, or "" */
::method nearSpace
  expose oracle
  use strict arg ns, n
  want = (ns || "." || n)~upper
  best = ""; at = 3
  do s over oracle~namespaces
    if s~upper == want then return s
    if abs(s~length - want~length) > 2 then iterate
    d = .CsNames~distance(s~upper, want)
    if d < at then do; at = d; best = s; end
  end
  return best

::method elsewhere private
  use strict arg lex, d
  i = lex~indexAt(d["s"]); T = lex~tokens
  if i >= T~items then return .false
  k = i + 1
  if T[k]~v == "<" then do; k = lex~typeArguments(k) + 1; if k = 1 | k > T~items then return .false; end
  if T[k]~v \== "." then return .false
  return T[i]~v~left(1)~verify(xrange("A", "Z")) = 0

::method slip private
  use strict arg a, b
  if a~length < 4 | b~length < 4 | .CsWords~keyword(b) then return .false
  if a || "s" == b | b || "s" == a then return .false
  return .CsNames~distance(a~upper, b~upper) = 1

::method assigned private
  use strict arg lex, n
  T = lex~tokens
  do i = 1 to T~items - 1
    if T[i]~v \== n then iterate
    if T[i + 1]~v \== "=" then return .false
    if i = 1 then return .true
    return wordpos(T[i - 1]~v, "; { } )") > 0
  end
  return .false

::method inUsing
  use strict arg lex, pos
  i = lex~indexAt(pos); T = lex~tokens
  if i > T~items then return .false
  do while i > 1
    if wordpos(T[i - 1]~v, ". using static global =") = 0 & T[i]~k == "id" & T[i - 1]~v \== "." then return .false
    if T[i - 1]~v == "using" then return .true
    i = i - 1
  end
  return .false

/* ---- a text's shape ---- */
::method headEnd class
  use strict arg lex
  T = lex~tokens
  e = 0; i = 1
  do while i <= T~items
    if T[i]~v == "global" & i < T~items then if T[i + 1]~v == "using" then i = i + 1
    if T[i]~v \== "using" then leave
    j = i
    do while j <= T~items
      if T[j]~v == ";" | T[j]~v == "(" then leave
      j = j + 1
    end
    if j > T~items then leave
    if T[j]~v == "(" then leave
    e = T[j]~e - 1
    i = j + 1
  end
  return e

::method shapeOf class
  use strict arg lex
  T = lex~tokens
  depth = 0
  members = .false; plain = .false; start = .true
  do i = 1 to T~items
    v = T[i]~v
    if T[i]~k == "op" then do
      if v == "{" | v == "(" then depth = depth + 1
      if v == "}" | v == ")" then depth = depth - 1
    end
    if depth \= 0 & v \== "(" then iterate
    if depth = 0 & T[i]~k == "id" & i < T~items then do
      if wordpos(v, "class interface enum struct namespace") > 0 | (v == "record" & T[i + 1]~k == "id") then return "unit"
      if wordpos(v~lower, "public private protected internal override virtual def") > 0 then members = .true
    end
  end
  if members then return "members"
  return "statements"

::method brief class
  use strict arg d
  s = d["msg"]
  do cut over .array~of(" and no accessible extension method", " (are you missing a using directive or an assembly reference?)", " (are you missing an assembly reference?)", " (are you missing a cast?)")
    p = s~pos(cut)
    if p = 0 then iterate
    if cut~left(4) == " and" then s = s~left(p - 1)
    else s = s~delStr(p, cut~length)
  end
  return s~changeStr("Slam__Fragment.", "")~space

::method explain private
  use strict arg d, v
  s = d["code"] self~class~brief(d)
  if d["code"] == "CS0103" then do
    i = v["lex"]~indexAt(d["s"]); T = v["lex"]~tokens
    if i < T~items then if T[i]~v~left(1)~datatype("U") & T[i + 1]~v == "(" then s = s "If it is a class, new is missing before it."
  end
  if wordpos(d["code"], "CS1061 CS0117") > 0 then do
    m = self~members(v, d["s"])
    names = .set~new
    do x over m["members"]; names~put(x["name"]); end
    parse value d["msg"] with "definition for '" n "'"
    near = .CsNames~nearest(n, names)
    if near~items > 0 then s = s || "; the nearest it has:" near~makeString("L", ", ")
    else if names~items > 0 then do
      like = ""
      parse value d["msg"] with "definition for '" wanted "'"
      do z over names; if .CsNames~folded(z) == .CsNames~folded(wanted) then like = z; end
      if like == "" then s = s || "; it has nothing like that name"
      else s = s || "; it has" like || ", which does not fit here either"
    end
  end
  return s

/* the oracle asked in this text's own positions */
::method members
  use strict arg v, pos
  m = v["report"]~members(self~full(v, pos))
  m["s"] = self~own(v, m["s"]); m["e"] = self~own(v, m["e"])
  return m
::method expression
  use strict arg v, s, e
  x = v["report"]~expression(self~full(v, s), self~full(v, e))
  x["s"] = self~own(v, x["s"]); x["e"] = self~own(v, x["e"])
  return x
::method full private
  use strict arg v, p
  if v["pre"] > 0 & p > v["head"] then return p + v["pre"]
  return p
::method own
  use strict arg v, p
  if v["pre"] > 0 & p > v["head"] + v["pre"] then return p - v["pre"]
  return p

/* ---- fault by fault ---- */
::method solve private
  expose dead
  use strict arg text
  v = self~look(text)
  seen = .set~new
  do pass = 1 to 300
    todo = .array~new; rest = .array~new
    do d over v["errors"]            /* names and keywords first: they settle types */
      if wordpos(d["code"], "CS0246 CS0103 CS0234 CS0673") > 0 then todo~append(d)
      else rest~append(d)
    end
    todo~appendAll(rest)
    do d over v["context"]
      if d["code"] == "CS0103" then if self~elsewhere(v["lex"], d) then todo~append(d)
    end
    if todo~items = 0 then leave
    seen~put(v["text"])
    found = .false
    do d over todo
      line = v["lex"]~lineOf(d["pos"])
      best = .nil; ties = .array~new
      do c over .CsProposals~new(v, d, self)~list
        if v["context"]~hasItem(d) & \c["strict"] then iterate
        id = d["key"] || "0a"x || c["what"] || line
        if dead~hasIndex(id) then iterate
        t = self~apply(v["text"], c["splices"])
        if t == v["text"] | seen~hasIndex(t) then iterate
        w = self~look(t)
        if \self~better(v, d, w, c) then do; dead~put(id); iterate; end
        score = w["errors"]~items + w["context"]~items
        ties~append(.array~of(score, c))
        if best == .nil | score < bestScore then do; best = c; bestView = w; bestScore = score; end
        if c["only"] then leave
      end
      if best == .nil then iterate
      what = best["what"]; f = best["flag"]; others = ""
      do x over ties
        if x[2]["what"] \== best["what"] & others~pos(x[2]["what"]) = 0 & x[1] = bestScore & \best["first"] then others = others "or" x[2]["what"]
      end
      if others \== "" then do; what = what "(also possible:" others~strip~subWord(2) || ")"; f = "A"; end
      self~note(best["code"], line, what, f)
      v = bestView; found = .true
      leave
    end
    if \found then leave
  end
  return v

::method apply
  use strict arg text, splices
  s = splices~copy
  do while s~items > 0
    m = 1
    do i = 2 to s~items
      if s[i][1] >= s[m][1] then m = i
    end
    x = s[m]
    text = text~left(x[1] - 1) || x[3] || text~substr(x[1] + x[2])
    s~delete(m)
  end
  return text

::method moved private
  use strict arg pos, splices
  q = pos
  do x over splices
    if x[1] + x[2] <= pos then q = q + x[3]~length - x[2]
  end
  return q

::method better private
  use strict arg v, d, w, c
  if v["parse"] > 0 then do
    if w["parse"] = 0 then return .true
    a = self~moved(v["errors"][1]["pos"], c["splices"]); b = w["errors"][1]["pos"]
    return b > a | (b = a & w["parse"] < v["parse"])
  end
  if w["parse"] > 0 then return .false
  /* a type of this project may only share its name with the .NET one */
  if c["code"] == "USING_ADDED" & v["context"]~items > 0 then do
    was = .set~new
    do x over v["errors"]; was~put(x["key"]); end
    do x over v["context"]; was~put(x["key"]); end
    do x over w["errors"]
      if was~hasIndex(x["key"]) then iterate
      if wordpos(x["code"], "CS1729 CS0723 CS0721 CS0305 CS0308 CS0118") > 0 then return .false
      if wordpos(x["code"], "CS1061 CS0117") > 0 then if self~nothingLike(w, x) then return .false
    end
  end
  p = self~moved(d["pos"], c["splices"])
  all = .array~new; all~appendAll(w["errors"]); all~appendAll(w["context"])
  do x over all
    if x["key"] == d["key"] & x["pos"] = p then return .false
  end
  old = .set~new
  do x over v["errors"]; old~put(x["key"]); end
  /* nothing new where the fault was, nor on the text just written */
  zones = .array~of(.array~of(self~moved(d["s"], c["splices"]), self~moved(d["e"], c["splices"])))
  do s over c["splices"]
    a = self~moved(s[1], c["splices"])
    if s[2] > 0 then a = s[1] + self~moved(s[1], c["splices"]) - s[1]
    if s[3] \== "" then zones~append(.array~of(a, a + s[3]~length))
  end
  do x over w["errors"]
    if old~hasIndex(x["key"]) then iterate
    if c["loose"] & wordpos(x["code"], "CS0246 CS0103 CS1061 CS0117 CS0234") > 0 then iterate
    do z over zones
      if x["pos"] >= z[1] & x["pos"] < max(z[2], z[1] + 1) then return .false
    end
  end
  return w["errors"]~items <= v["errors"]~items | c["loose"]

/* a class name .NET also has, but .NET's did not fit: somebody else's */
::method leftOver private
  use strict arg v
  e = .array~new; names = .set~new
  project = v["context"]~items > 0 | self~partOfMore(v["lex"])
  do d over v["context"]
    parse value d["msg"] with "'" n "'"
    names~put(n)
  end
  do d over v["errors"]
    parse value d["msg"] with "'" n "'"
    p = n~pos("<"); if p > 0 then n = n~left(p - 1)
    capital = n~left(1)~verify(xrange("A", "Z")) = 0
    if d["code"] == "CS0246" & capital then do; v["context"]~append(d); names~put(n); iterate; end
    if d["code"] == "CS0103" & capital & v["context"]~items > 0 then do
      i = v["lex"]~indexAt(d["s"])
      if i < v["lex"]~tokens~items then if v["lex"]~tokens[i + 1]~v == "(" then do; v["context"]~append(d); names~put(n); iterate; end
    end
    if d["code"] == "CS0103" & self~elsewhere(v["lex"], d) then do; v["context"]~append(d); names~put(n); iterate; end
    /* an extension method, or a type of this project with a name .NET has too */
    if project & d["code"] == "CS1061" then if d["msg"]~pos("'?'") = 0 then if self~nothingLike(v, d) then do; v["context"]~append(d); iterate; end
    if project & wordpos(d["code"], "CS0307 CS0305 CS0118 CS8130 CS0411 CS0815 CS1501 CS1729 CS7036 CS1941 CS1942 CS1936") > 0 then do; v["context"]~append(d); iterate; end
    if v["context"]~items > 0 & self~statementHas(v["lex"], d["pos"], names) then do; v["context"]~append(d); iterate; end
    e~append(d)
  end
  v["errors"] = e
  return v

/* does the text declare or lean on a namespace that is not .NET's? */
::method partOfMore private
  expose oracle
  use strict arg lex
  T = lex~tokens
  do i = 1 to T~items - 1
    if T[i]~v == "namespace" then return .true
    if T[i]~v \== "using" | T[i + 1]~k \== "id" then iterate
    ns = ""; j = i + 1
    do while j <= T~items; if wordpos(T[j]~v, "; ( =") > 0 then leave; ns = ns || T[j]~v; j = j + 1; end
    if j <= T~items then if T[j]~v == ";" & \oracle~namespaces~hasIndex(ns) then return .true
  end
  return .false

::method nothingLike private
  use strict arg v, d
  parse value d["msg"] with "definition for '" n "'"
  do x over self~members(v, d["s"])["members"]
    if .CsNames~folded(x["name"]) == .CsNames~folded(n) then return .false
  end
  return .true

::method statementHas private
  use strict arg lex, pos, names
  T = lex~tokens
  a = min(lex~indexAt(pos), T~items)
  do while a > 1
    if wordpos(T[a - 1]~v, "; { }") > 0 then leave
    a = a - 1
  end
  do k = a to T~items
    if T[k]~v == ";" then leave
    if T[k]~k == "id" then if names~hasIndex(T[k]~v) then return .true
  end
  return .false

/* ---- code that compiles ---- */
::method traps private
  expose warnings pythonic suggested edits hang
  use strict arg v
  do pass = 1 to 60
    r = .CsTraps~new(v, self, pythonic)~run
    if r["fixes"]~items = 0 then leave
    done = .false
    do c over r["fixes"]
      w = self~look(self~apply(v["text"], c["splices"]))
      if w["errors"]~items > 0 then iterate
      self~note(c["code"], v["lex"]~lineOf(c["splices"][1][1]), c["what"], c["flag"])
      v = w; done = .true
      leave
    end
    if \done then leave
  end
  do c over r["fixes"]
    warnings~append(.CsEdit~make(c["code"], v["lex"]~lineOf(c["splices"][1][1]), c["what"]))
  end
  splices = .array~new
  do x over r["warnings"]
    warnings~append(.CsEdit~make(x[1], v["lex"]~lineOf(x[2]), x[3]))
    if x[4] \== .nil then splices~append(x[4])
  end
  if splices~items > 0 then do
    keep = .array~new
    do s over splices
      inside = .false
      do o over splices
        if o \== s & s[1] >= o[1] & s[1] + s[2] <= o[1] + o[2] then inside = .true
      end
      if \inside then keep~append(s)
    end
    w = self~look(self~apply(v["text"], keep))
    if w["errors"]~items = 0 then suggested = w["text"]
  end
  return v

::method lang
  expose oracle
  return oracle
