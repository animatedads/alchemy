/* RepairJava.cls -- check and fix the Java an LLM got wrong, and prove it.
 *
 *  Architecture: Tom Dyer (Java for the SLAM decision service: wrong casts,
 *    casing slips, and LLMs that thought they were writing Python; ask what
 *    is legal through BSF4ooRexx instead of remembering it).
 *  Code: Claude (Opus 5.6), 2026-12-21.
 *  Judge: the JDK's javac, in process (JavaOracle.cls). Never runs the code.
 *
 *  JavaRepair~new([oracle])~repair(text) -> Directory, the same shape as
 *  JclRepair's: text, edits (code, line, what), hang_on, valid, warnings,
 *  and partial (when REFUSED: the text with the fixes that could be made).
 *    hang_on: ""          right, or every fault had one right fix
 *             AMBIGUOUS   compiles, but a fix chose a meaning
 *             INCOMPLETE  cut-off input was closed
 *             UNCHECKED   what is left depends on names this check cannot
 *                         see (a library, another file, code around a
 *                         fragment)
 *             REFUSED     no fix found: text comes back unchanged
 *    shape: unit, members (methods without a class) or statements.
 *    suggested: only when a warning says what was probably meant: the text
 *    with those forms in, compiled. text itself is not changed by warnings.
 *  ~check(text) -> "" or the first error.
 *  ~legal(type, name) -> what the type really has: legal, matches, nearest.
 *
 *  RULES
 *  - Code that compiles is never edited, except a cast or a loop that fails
 *    every time it runs (JavaCasts.cls).
 *  - A candidate fix is kept only if the compiler then no longer reports
 *    that fault and reports nothing on the new text.
 *  - Names come from the compiler's own view of the type, not from a list.
 */
::requires "JavaOracle.cls"
::requires "JavaPython.cls"
::requires "JavaCasts.cls"

::class JavaRepair public
::constant module_version "0.1.2"
::constant module_lastChanged "2026-12-24"
::attribute oracle get

::method init
  expose oracle
  use strict arg oracle = (.JavaOracle~new)

::method repair
  expose oracle
  use strict arg text
  return .JavaFixer~new(text, oracle)~run

::method check
  expose oracle
  use strict arg text
  v = .JavaFixer~new(text, oracle)~look(text)
  if v["errors"]~items = 0 then return ""
  d = v["errors"][1]
  return "line" v["lex"]~lineOf(d["pos"]) || ":" .JavaFixer~brief(d)

/* does the type have that member? */
::method legal
  expose oracle
  use strict arg type, name
  r = oracle~check("class Snippet { }")
  t = type
  if t~pos(".") = 0 then do
    c = .JavaFixer~ranked(oracle~classes(t))
    if c~items > 0 then t = c[1]
  end
  out = .directory~new
  out["type"] = t; out["name"] = name
  m = r~members(t)
  out["known"] = m~items > 0
  sigs = .array~new
  do x over m
    if x["name"] == name then sigs~append(x["sig"])
  end
  out["matches"] = sigs; out["legal"] = sigs~items > 0
  out["nearest"] = .JavaText~nearest(name, m)
  return out

::method close
  expose oracle
  oracle~close

::class JavaEdit public
::constant module_version "0.1.2"
::constant module_lastChanged "2026-12-24"
::method make class
  use strict arg code, line, what
  d = .directory~new
  d["code"] = code; d["line"] = line; d["what"] = what
  return d

/* One source being repaired */
::class JavaFixer public
::constant module_version "0.1.2"
::constant module_lastChanged "2026-12-24"

::method init
  expose original oracle edits hang shape warnings dead pythonic stopped suggested
  use strict arg original, oracle
  edits = .array~new; warnings = .array~new
  hang = ""; shape = ""; pythonic = .false; stopped = .false; suggested = ""
  dead = .set~new

::method run
  expose original oracle edits hang shape warnings stopped suggested
  out = .directory~new
  out["edits"] = edits; out["warnings"] = warnings
  text = self~unfence(original)
  v = self~look(text)
  if v["errors"]~items > 0 then do
    text = self~rewrite(v)
    if stopped then do
      out["shape"] = shape
      out["text"] = original; out["partial"] = text; out["hang_on"] = "REFUSED"; out["valid"] = 0
      return out
    end
    v = self~solve(text)
    v = self~leftOver(v)
  end
  out["shape"] = shape
  if v["errors"]~items > 0 then do
    do d over v["errors"]
      edits~append(.JavaEdit~make("NO_FIX", v["lex"]~lineOf(d["pos"]), self~explain(d, v)))
    end
    self~context(v)
    out["text"] = original; out["partial"] = v["text"]
    out["hang_on"] = "REFUSED"; out["valid"] = 0
    return out
  end
  if v["context"]~items = 0 then v = self~casts(v)
  self~context(v)
  if suggested \== "" then out["suggested"] = suggested
  out["text"] = v["text"]
  out["valid"] = edits~items = 0
  if hang == "" & v["context"]~items > 0 then hang = "UNCHECKED"
  if hang == "UNCHECKED" then out["valid"] = 0
  out["hang_on"] = hang
  return out

::method context private
  expose warnings
  use strict arg v
  seen = .set~new
  do d over v["context"]
    b = self~class~brief(d)
    if seen~hasIndex(b) then iterate
    seen~put(b)
    warnings~append(.JavaEdit~make("UNCHECKED", v["lex"]~lineOf(d["pos"]), b "(not in this source or the JDK)"))
  end
  if v["context"]~items = 0 then return
  /* a call on something unknown goes unreported by the compiler: say so when
     the name is one another language uses */
  T = v["lex"]~tokens
  do i = 1 to T~items - 1
    if T[i + 1]~v \== "(" | T[i]~k \== "id" then iterate
    if wordpos(T[i]~v, "print len str range input isinstance not sorted sum puts println") = 0 then iterate
    if i > 1 then if T[i - 1]~v == "." | T[i - 1]~k == "id" & T[i - 1]~v \== "return" | T[i - 1]~v == ">" | T[i - 1]~v == "]" then iterate
    if seen~hasIndex(T[i]~v) then iterate
    seen~put(T[i]~v)
    warnings~append(.JavaEdit~make("UNCHECKED", v["lex"]~lineOf(T[i]~s), T[i]~v || "() is not Java's own, and the compiler could not judge it here because of the unknown names"))
  end

::method flag private
  expose hang
  use strict arg f
  if f == "A" then hang = "AMBIGUOUS"
  if f == "I" & hang == "" then hang = "INCOMPLETE"

::method note
  expose edits
  use strict arg code, line, what, f = ""
  edits~append(.JavaEdit~make(code, line, what))
  self~flag(f)

/* ---- the text around the code ---- */
::method unfence private
  expose warnings
  use strict arg t
  nl = "0a"x
  lines = t~changeStr("0d0a"x, nl)~makeArray(nl)
  open = 0; best = 0; close = 0; blocks = 0; bestJava = .false
  do i = 1 to lines~items
    l = lines[i]~strip
    if l~left(3) \== "```" then iterate
    if open = 0 then do
      open = i
      tag = l~substr(4)~strip~lower
      blocks = blocks + 1
      if best = 0 | (tag == "java" & \bestJava) then do
        best = i; bestJava = (tag == "java"); close = 0
      end
    end
    else do
      if best = open then close = i
      open = 0
    end
  end
  if best = 0 then return t
  if close = 0 then close = lines~items + 1
  self~note("FENCE_REMOVED", best, "the code taken out of its fence")
  if blocks > 1 then warnings~append(.JavaEdit~make("OTHER_BLOCKS", best, "the text holds" blocks "code blocks; one was read"))
  code = ""
  do i = best + 1 to close - 1
    code = code || lines[i] || nl
  end
  return code

/* ---- the compiler's view of a text ----
   Directory: text, lex, errors, context, parse (error count), report.
   Positions are positions in text, whatever was wrapped round it. */
::method look
  expose oracle shape
  use strict arg text
  lex = .JavaLex~new(text)
  if shape == "" then self~chooseShape(text, lex)
  return self~lookAs(text, lex, shape)

::method chooseShape private
  expose shape
  use strict arg text, lex
  first = self~class~shapeOf(lex)
  shape = first
  if first == "unit" then return
  v = self~lookAs(text, lex, first)
  if v["parse"] = 0 then return
  other = "members"
  if first == "members" then other = "statements"
  w = self~lookAs(text, lex, other)
  if w["parse"] < v["parse"] then shape = other

::method lookAs private
  expose oracle
  use strict arg text, lex, shp
  nl = "0a"x
  head = self~class~headEnd(lex)
  pre = ""; post = ""
  if shp == "members" then do; pre = "class Slam__Fragment {"; post = nl || "}"; end
  if shp == "statements" then do
    pre = "class Slam__Fragment { static void slam__run() throws Throwable {"
    if self~class~returnsValue(lex) then pre = "class Slam__Fragment { static <T__> T__ slam__run() throws Throwable {"
    post = nl || "}}"
  end
  full = text~left(head) || pre || text~substr(head + 1) || post
  rep = oracle~check(full, self~class~unitName(lex))
  v = .directory~new
  v["text"] = text; v["lex"] = lex; v["report"] = rep; v["head"] = head; v["pre"] = pre~length
  errs = .array~new; ctx = .array~new; asked = .directory~new
  lastPos = text~length + 1
  foreign = self~foreignImports(lex)
  do d over rep~errors
    if d["code"] == "err.class.public.should.be.in.file" then iterate
    if shp \== "unit" then do
      raw = d["pos"]
      do k over .array~of("pos", "s", "e")
        if d[k] > head + pre~length then d[k] = d[k] - pre~length
        else if d[k] > head then d[k] = head + 1
      end
      if raw > head & raw <= head + pre~length then iterate
      if d["pos"] > lastPos then do
        if rep~parseErrors = 0 then iterate
        d["pos"] = lastPos; d["s"] = min(d["s"], lastPos); d["e"] = min(d["e"], lastPos)
      end
    end
    d["key"] = d["code"] d["msg"]
    if rep~parseErrors = 0 then do
      /* the same complaint about the same words has the same answer */
      ask = d["key"] || "0a"x || text~substr(d["s"], d["e"] - d["s"] + 1)
      if \asked~hasIndex(ask) then asked[ask] = self~unseen(d, shp, foreign, lex, text)
      if asked[ask] then do; ctx~append(d); iterate; end
    end
    errs~append(d)
  end
  /* one unknown name breaks others: what the compiler then takes for Object,
     in the same statement, is not a fault of its own */
  if ctx~items > 0 & rep~parseErrors = 0 then do
    unknown = .set~new
    do d over ctx
      unknown~put(.JavaText~symbol(d)["name"])
    end
    keep = .array~new
    do d over errs
      if d["msg"]~pos("java.lang.Object") > 0 then if self~statementHas(lex, d["pos"], unknown) then do; ctx~append(d); iterate; end
      keep~append(d)
    end
    errs = keep
  end
  v["errors"] = errs; v["context"] = ctx; v["parse"] = rep~parseErrors
  return v

/* does the statement round a position use one of these names? */
::method statementHas private
  use strict arg lex, pos, names
  T = lex~tokens
  i = min(lex~indexAt(pos), T~items)
  a = i
  do while a > 1
    if wordpos(T[a - 1]~v, "; { }") > 0 then leave
    a = a - 1
  end
  do k = a to T~items
    if T[k]~v == ";" then leave
    if T[k]~k == "id" then if names~hasIndex(T[k]~v) then return .true
  end
  return .false

/* a fault that only a name outside this source could settle? */
::method unseen private
  expose oracle
  use strict arg d, shp, foreign, lex, text
  c = d["code"]
  if c == "err.doesnt.exist" then do
    p = d["lines"][1]~word(2)
    f = p~makeArray(".")[1]
    if f~lower == "java" then return .false
    if f~lower == "javax" then return p~left(5) \== "javax" | oracle~classes(text~substr(d["s"], d["e"] - d["s"])~makeArray(".")~lastItem)~items = 0
    if lex~indexAt(d["s"]) <= lex~tokens~items then do
      if self~inImport(lex, d["s"]) then return .true
    end
    if p~pos(".") = 0 then return oracle~classesCaseless(p)~items = 0
    return .true
  end
  if c~left(16) \== "err.cant.resolve" then do
    /* overriding a method of a supertype this check cannot see */
    if c == "err.method.does.not.override.superclass" then return foreign["super"]
    return .false
  end
  sym = .JavaText~symbol(d)
  if sym["kind"] == "class" then do
    n = sym["name"]
    if n~pos(".") > 0 then return .true
    if foreign~hasIndex("import:" || n) then return .true
    /* import javax.sip.*; Dialog: more likely from there than from java.awt */
    if foreign~hasIndex("wild") then do
      c = self~class~ranked(oracle~classesCaseless(n))
      if c~items > 0 then if wordpos(c[1]~left(c[1]~lastPos(".") - 1), "java.lang java.util java.io java.nio.file java.util.function java.util.stream java.time java.math") = 0 then return .true
    end
    if .JavaNames~typeAlias(n) \== "" then return .false
    if self~sourceTypes(lex, n)~items > 0 then return .false
    if .JavaWords~keyword(n~lower) then return .false
    if self~nearClass(n) \== "" then return .false
    return oracle~classesCaseless(n)~items = 0
  end
  /* a name taken from a JDK class (System.Out): the compiler knows them all */
  if sym["on"]~left(5) == "java." | sym["on"]~left(6) == "javax." then return .false
  if sym["on"] \== "" & sym["where"] \== "class" & sym["where"] \== "interface" & sym["where"] \== "enum" & sym["where"] \== "@interface" & sym["on"]~left(14) \== "Slam__Fragment" then do
    return .false
  end
  if sym["where"] == "class" & foreign["super"] & shp == "unit" then return self~plausible(sym, lex) | self~elsewhere(lex, d)
  if sym["kind"] == "variable" & self~elsewhere(lex, d) then do
    n = sym["name"]
    if .JavaNames~varAlias(n) \== "" then return .false
    if self~sourceTypes(lex, n)~items > 0 then return .false
    return oracle~classesCaseless(n)~items = 0
  end
  if shp == "unit" then return .false
  return self~plausible(sym, lex)

/* Json.parse(x): a capital and a dot make it a class, perhaps in another file */
::method elsewhere private
  use strict arg lex, d
  i = lex~indexAt(d["s"])
  if i >= lex~tokens~items then return .false
  nx = lex~tokens[i + 1]~v
  if nx \== "." & nx \== "::" then return .false
  n = lex~tokens[i]~v
  return n~left(1)~verify(xrange("A", "Z")) = 0

/* a name that is not a known slip: it may well exist outside the fragment */
::method plausible private
  use strict arg sym, lex
  n = sym["name"]
  if .JavaNames~varAlias(n) \== "" | .JavaNames~isFree(n) then return .false
  if sym["kind"] == "variable" then if self~jdkClassLike(n) then return .false
  do t over lex~tokens
    if t~k \== "id" then iterate
    if t~v == n then iterate
    if t~v~upper == n~upper then return .false
    if self~slip(n, t~v) then return .false
  end
  if sym["kind"] == "variable" then if self~assigned(lex, n) then return .false
  return .true

/* one letter apart, and not a plural */
::method slip private
  use strict arg a, b
  if a~length < 4 | b~length < 4 | .JavaWords~keyword(b) then return .false
  if a || "s" == b | b || "s" == a then return .false
  return .JavaNames~distance(a~upper, b~upper) = 1

/* a java.lang or java.util class one letter from an unknown name, or "" */
::method nearClass
  expose oracle
  use strict arg n
  if n~length < 5 then return ""
  hit = ""
  do c over oracle~common
    if self~slip(n, c) then do
      if hit \== "" then return ""
      hit = c
    end
  end
  return hit

::method jdkClassLike private
  expose oracle
  use strict arg n
  do c over oracle~classesCaseless(n)
    if c~left(10) == "java.lang." & c~countStr(".") = 2 then return .true
  end
  return .false

/* is there a plain  name = ...  that could be its declaration? */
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

::method inImport private
  use strict arg lex, pos
  i = lex~indexAt(pos)
  if i > lex~tokens~items then return .false
  do while i > 1
    v = lex~tokens[i]~v
    if v == "import" then return .true
    if v == ";" then return .false
    i = i - 1
  end
  return lex~tokens[1]~v == "import"

::method foreignImports private
  use strict arg lex
  f = .directory~new
  f["super"] = .false
  T = lex~tokens
  i = 1
  declared = .set~new
  do j = 1 to T~items - 1
    if wordpos(T[j]~v, "class interface enum record") > 0 then declared~put(T[j + 1]~v)
  end
  do j = 1 to T~items - 1
    if T[j]~v == "extends" | T[j]~v == "implements" then do
      do m = j + 1 to T~items
        if T[m]~v == "{" then leave
        if T[m]~k \== "id" then iterate
        if declared~hasIndex(T[m]~v) | T[m]~v == "implements" then iterate
        if self~jdkHas(T[m]~v) = 0 then f["super"] = .true
      end
    end
  end
  do while i <= T~items
    if T[i]~v \== "import" then do; i = i + 1; iterate; end
    path = ""
    j = i + 1
    do while j <= T~items
      if T[j]~v == ";" then leave
      if T[j]~v \== "static" then path = path || T[j]~v
      j = j + 1
    end
    if path~left(5)~lower \== "java." then do
      last = path~substr(path~lastPos(".") + 1)
      if last == "*" then f["wild"] = .true
      else f["import:" || last] = .true
    end
    i = j + 1
  end
  return f

::method jdkHas private
  expose oracle
  use strict arg n
  return oracle~classesCaseless(n)~items

::method sourceTypes private
  use strict arg lex, n
  out = .array~new
  T = lex~tokens
  do j = 1 to T~items - 1
    if wordpos(T[j]~v, "class interface enum record") > 0 then if T[j + 1]~v~upper == n~upper & T[j + 1]~v \== n then out~append(T[j + 1]~v)
  end
  return out

/* ---- reading a text's shape ---- */
::method headEnd class
  use strict arg lex
  T = lex~tokens
  e = 0; i = 1
  do while i <= T~items
    if T[i]~v \== "import" & T[i]~v \== "package" then leave
    j = i
    do while j <= T~items
      if T[j]~v == ";" then leave
      j = j + 1
    end
    if j > T~items then leave
    e = T[j]~e - 1
    i = j + 1
  end
  return e

::method unitName class
  use strict arg lex
  T = lex~tokens
  depth = 0; pub = .false
  do i = 1 to T~items - 1
    v = T[i]~v
    if v == "{" then depth = depth + 1
    if v == "}" then depth = depth - 1
    if depth \= 0 then iterate
    if v == "public" then pub = .true
    if pub & wordpos(v, "class interface enum record") > 0 & T[i + 1]~k == "id" then do
      n = T[i + 1]~v
      if n~verify(xrange("A", "Z") || xrange("a", "z") || "0123456789_") = 0 & n~length <= 100 then return n
    end
  end
  return "Snippet"

::method shapeOf class
  use strict arg lex
  T = lex~tokens
  depth = 0
  do i = 1 to T~items
    v = T[i]~v
    if v == "{" | v == "(" then depth = depth + 1
    if v == "}" | v == ")" then depth = depth - 1
    if depth = 0 & T[i]~k == "id" & i < T~items then do
      if wordpos(v~lower, "class interface enum record") > 0 & T[i + 1]~k == "id" then do
        if i > 1 then if T[i - 1]~v == "." then iterate
        return "unit"
      end
    end
  end
  /* a method:  type name ( ... ) [throws X] {   or an annotation or modifier first */
  depth = 0
  do i = 1 to T~items
    v = T[i]~v
    if v == "{" then depth = depth + 1
    if v == "}" then depth = depth - 1
    if depth \= 0 then iterate
    if v == "def" & T[i]~k == "id" then return "members"
    if v == "(" & i > 2 then do
      a = T[i - 1]; b = T[i - 2]
      if a~k \== "id" then iterate
      if .JavaWords~keyword(a~v) then iterate
      if b~k == "id" | b~v == ">" | b~v == "]" then do
        if wordpos(b~v, "new return throw else in and or not assert case do") > 0 then iterate
        m = lex~match(i)
        if m = 0 | m >= T~items then iterate
        n = T[m + 1]~v
        if n == "{" | n == "throws" then return "members"
      end
    end
  end
  return "statements"

::method returnsValue class
  use strict arg lex
  T = lex~tokens
  do i = 1 to T~items - 1
    if T[i]~v == "return" then if T[i + 1]~v \== ";" & T[i + 1]~v \== "}" then return .true
  end
  return .false

::method brief class
  use strict arg d
  L = d["lines"]
  s = L[1]
  do i = 2 to min(L~items, 4)
    s = s || ";" L[i]~space
  end
  if s~length > 300 then s = s~left(297) || "..."
  return .JavaText~plain(s)

::method ranked class
  use strict arg list
  order = "java.lang java.util java.io java.nio.file java.util.function java.util.stream java.time java.math java.util.concurrent java.util.regex java.net java.text java.util.concurrent.atomic"
  out = .array~new
  do p over order~makeArray(" ")
    do c over list
      if c~left(c~lastPos(".") - 1) == p then out~append(c)
    end
  end
  do c over list
    if out~hasItem(c) then iterate
    out~append(c)
  end
  return out

::method explain private
  use strict arg d, v
  s = self~class~brief(d)
  if d["code"]~left(16) == "err.cant.resolve" then do
    y = .JavaText~symbol(d)
    if y["on"] \== "" & (y["kind"] == "method" | y["kind"] == "variable") then do
      m = v["report"]~members(y["on"])
      near = .JavaText~nearest(y["name"], m)
      if m~items > 0 then do
        if near~items > 0 then s = s || "; the nearest it has:" near~makeString("L", ", ")
        else if y["where"] \== "class" then s = s || "; it has nothing like that name"
      end
    end
  end
  return s

/* ---- rewriting what no Java parser reads (words, quotes, Python blocks) ---- */
::method rewrite private
  expose shape pythonic stopped
  use strict arg v
  reader = .JavaPython~new(v["text"], v["parse"], self)
  text = reader~run
  pythonic = reader~isPython
  stopped = reader~stopped
  if text \== v["text"] then shape = ""
  return text

/* ---- fault by fault ---- */
::method solve private
  expose edits dead
  use strict arg text
  v = self~look(text)
  seen = .set~new
  do pass = 1 to 300
    todo = v["errors"]~copy
    do d over v["context"]
      if self~elsewhere(v["lex"], d) then todo~append(d)
    end
    if todo~items = 0 then leave
    seen~put(v["text"])
    found = .false
    do d over todo
      line = v["lex"]~lineOf(d["pos"])
      cands = .JavaProposals~new(v, d, self)~list
      best = .nil
      choices = .array~new
      do c over cands
        if v["context"]~hasItem(d) & \c["strict"] then iterate
        id = d["key"] || "0a"x || c["what"] || line
        if dead~hasIndex(id) then iterate
        t = self~apply(v["text"], c["splices"])
        if t == v["text"] | seen~hasIndex(t) then iterate
        w = self~look(t)
        if \self~better(v, d, w, c) then do; dead~put(id); iterate; end
        score = w["errors"]~items + w["context"]~items
        if best == .nil then do; best = c; bestView = w; bestScore = score; end
        else if score < bestScore then do; best = c; bestView = w; bestScore = score; end
        choices~append(.array~of(score, c))
        if c["only"] then leave
      end
      if best == .nil then iterate
      what = best["what"]
      others = ""
      do x over choices
        if x[2] \== best & x[1] = bestScore then others = others "or" x[2]["what"]
      end
      f = best["flag"]
      if others \== "" then do; what = what "(also possible:" others~strip~subWord(2) || ")"; f = "A"; end
      self~note(best["code"], line, what, f)
      v = bestView
      found = .true
      leave
    end
    if \found then leave
  end
  return v

::method apply
  use strict arg text, splices
  /* rightmost first, so earlier positions stay true */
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

/* where a position lands after the splices */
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
    a = self~moved(v["errors"][1]["pos"], c["splices"])
    b = w["errors"][1]["pos"]
    if b > a then return .true
    return .false
  end
  if w["parse"] > 0 then return .false
  p = self~moved(d["pos"], c["splices"])
  /* an import whose class then lacks what the text takes from it (Level.valueOf)
     is somebody else's class of that name */
  if c["code"] == "IMPORT_ADDED" then do
    fq = c["what"]~word(2)
    do x over w["errors"]
      if x["code"]~left(16) \== "err.cant.resolve" then iterate
      y = .JavaText~symbol(x)
      if y["where"] == "class" & y["on"] == fq & y["name"]~upper \== "" then if .JavaText~nearest(y["name"], w["report"]~members(fq))~items = 0 then return .false
    end
  end
  all = .array~new
  all~appendAll(w["errors"]); all~appendAll(w["context"])
  do x over all
    if x["key"] == d["key"] & x["pos"] = p then return .false
  end
  /* nothing new wrong on the text just written, nor where the fault was */
  old = .set~new
  do x over v["errors"]
    old~put(x["key"])
  end
  from = self~moved(d["s"], c["splices"]); to = max(from, self~moved(d["e"], c["splices"]))
  do x over w["errors"]
    if x["pos"] < from | x["pos"] > to | old~hasIndex(x["key"]) then iterate
    if x["pos"] = to & to > from & x["code"]~left(16) == "err.cant.resolve" & \c["strict"] then iterate
    if x["code"]~left(16) == "err.cant.resolve" & c["loose"] then iterate
    return .false
  end
  do s over c["splices"]
    from = self~moved(s[1], c["splices"])
    if s[3] == "" | c["loose"] then iterate
    do x over w["errors"]
      if x["pos"] >= from - 0 & x["pos"] < from + s[3]~length & \old~hasIndex(x["key"]) then do
        if x["code"]~left(16) == "err.cant.resolve" & .JavaText~symbol(x)["kind"] == "class" then iterate
        return .false
      end
    end
  end
  return w["errors"]~items <= v["errors"]~items + 1 | c["loose"]

/* ---- casts that compile and always fail, and legal code not meant ---- */
::method casts private
  expose warnings pythonic suggested
  use strict arg v
  do pass = 1 to 50
    r = .JavaCasts~new(v, pythonic)~run
    if r["fixes"]~items = 0 then leave
    done = .false
    do c over r["fixes"]
      w = self~look(self~apply(v["text"], c["splices"]))
      /* an import may be needed too */
      if w["errors"]~items > 0 then do
        saved = self~state
        w = self~solve(w["text"])
        if w["errors"]~items > 0 then do; self~restore(saved); iterate; end
        extra = self~since(saved)
      end
      else extra = .array~new
      self~note(c["code"], v["lex"]~lineOf(c["splices"][1][1]), c["what"], c["flag"])
      do x over extra
        self~note(x["code"], x["line"], x["what"])
      end
      v = w; done = .true
      leave
    end
    if \done then leave
  end
  do c over r["fixes"]
    warnings~append(.JavaEdit~make(c["code"], v["lex"]~lineOf(c["splices"][1][1]), c["what"]))
  end
  splices = .array~new
  do x over r["warnings"]
    warnings~append(.JavaEdit~make(x[1], v["lex"]~lineOf(x[2]), x[3]))
    if x[4] \== .nil then splices~append(x[4])
  end
  suggested = ""
  if splices~items > 0 then do
    /* one inside another cannot both be made */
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
  self~lint(v)
  return v

/* what the compiler itself warns of, where it bears on casts and numbers */
::method lint private
  expose warnings shape
  use strict arg v
  do d over v["report"]~warnings
    c = d["code"]
    code = ""
    if c == "warn.possible.loss.of.precision" then code = "LOSSY_ASSIGNMENT"
    if c == "warn.redundant.cast" then code = "REDUNDANT_CAST"
    if c == "warn.div.zero" then code = "DIVIDE_BY_ZERO"
    if c == "warn.prob.found.req" then code = "UNCHECKED_CAST"
    if code == "" then iterate
    p = d["pos"]
    if v["pre"] > 0 & p > v["head"] then p = p - v["pre"]
    warnings~append(.JavaEdit~make(code, v["lex"]~lineOf(p), self~class~brief(d)))
  end

/* a class name the JDK also has, but the JDK's class did not fit: it is
   somebody else's class of the same name */
::method leftOver private
  use strict arg v
  e = .array~new
  names = .set~new; unknown = .set~new
  do d over v["context"]
    unknown~put(.JavaText~symbol(d)["name"])
  end
  do d over v["errors"]
    /* a call whose arguments hold a name nobody here knows cannot be judged */
    if wordpos(d["code"], "err.ref.ambiguous err.cant.apply.symbol err.cant.apply.symbols err.cant.apply.diamond.1") > 0 & unknown~items > 0 then do
      T = v["lex"]~tokens
      i = v["lex"]~indexAt(d["pos"]); hit = .false; depth = 0
      do k = i to T~items
        if T[k]~v == ";" then leave
        if unknown~hasIndex(T[k]~v) then hit = .true
      end
      if hit then do; v["context"]~append(d); iterate; end
    end
    if d["code"]~left(16) == "err.cant.resolve" then do
      y = .JavaText~symbol(d)
      n = y["name"]
      cls = y["kind"] == "class" & n~left(1)~verify(xrange("A", "Z")) = 0
      if cls | (y["kind"] == "variable" & (self~elsewhere(v["lex"], d) | names~hasIndex(n))) then do
        names~put(n)
        v["context"]~append(d)
        iterate
      end
    end
    e~append(d)
  end
  v["errors"] = e
  return v

::method state private
  expose edits hang
  return .array~of(edits~items, hang)
::method restore private
  expose edits hang
  use strict arg s
  do while edits~items > s[1]
    edits~delete(edits~items)
  end
  hang = s[2]
::method since private
  expose edits
  use strict arg s
  out = .array~new
  do while edits~items > s[1]
    out~append(edits[s[1] + 1])
    edits~delete(s[1] + 1)
  end
  return out

::method jdk
  expose oracle
  use strict arg name, caseless = .false
  if caseless then return self~class~ranked(oracle~classesCaseless(name))
  return self~class~ranked(oracle~classes(name))

::method shapeName
  expose shape
  return shape

::method releaseAtLeast
  expose oracle
  use strict arg n
  if oracle~release == "" then return .true
  return oracle~release >= n

::requires "JavaProposals.cls"
