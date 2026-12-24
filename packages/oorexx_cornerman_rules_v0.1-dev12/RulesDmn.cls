/* RulesDmn.cls -- a DMN model (OMG Decision Model and Notation, XML) to an
 *  endpoint declaration. Decision tables become DECISION-TABLE rules, simple
 *  literal expressions become FEEL rules, and a decision that another one
 *  needs becomes a derived name. What cannot be carried over is named, never
 *  dropped in silence. Not a DMN engine.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesTests.cls"
::requires "RulesSay.cls"
::requires "RulesTable.cls"

/* A small XML reader: elements, attributes, text, CDATA. It refuses a DOCTYPE
   and any entity but the five of XML and numbers, so nothing is fetched and
   nothing can expand. */
::class RulesXml public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-23"
::attribute name get
::attribute attributes get
::attribute kids get
::attribute text
::method init
  expose name attributes kids text
  use strict arg name
  attributes = .directory~new; kids = .array~new; text = ""
/* the root, or text that says why not */
::method parse class
  use strict arg s
  stack = .array~new; root = .nil; i = 1; n = s~length
  do while i <= n
    j = s~pos("<", i); if j = 0 then j = n + 1
    if j > i & stack~items > 0 then do
      t = self~plain(s~substr(i, j - i)); if t == .nil then return "an entity that is not allowed, near character" i
      e = stack[stack~items]; e~text = e~text || t
    end
    if j > n then leave
    if s~substr(j, 4) == "<!--" then do; k = s~pos("-->", j + 4); if k = 0 then return "a comment has no end"; i = k + 3; iterate; end
    if s~substr(j, 9) == "<![CDATA[" then do; k = s~pos("]]>", j + 9); if k = 0 then return "a CDATA part has no end"; if stack~items = 0 then return "text outside the document"; e = stack[stack~items]; e~text = e~text || s~substr(j + 9, k - j - 9); i = k + 3; iterate; end
    if s~substr(j, 2) == "<?" then do; k = s~pos("?>", j + 2); if k = 0 then return "an instruction has no end"; i = k + 2; iterate; end
    if s~substr(j, 2) == "<!" then return "a DOCTYPE is not accepted"
    k = j + 1; q = ""
    do while k <= n; c = s~subchar(k); if q \== "" then do; if c == q then q = ""; end; else if c == '"' | c == "'" then q = c; else if c == ">" then leave; k = k + 1; end
    if k > n then return "a tag has no end, at character" j
    body = s~substr(j + 1, k - j - 1); i = k + 1
    if body~left(1) == "/" then do
      if stack~items = 0 then return "an end tag without a beginning, at character" j
      e = stack[stack~items]; if e~attributes["#tag"] \== body~substr(2)~strip then return "the tag" e~attributes["#tag"] "is not closed before character" j
      stack~remove(stack~items); if stack~items = 0 then root = e
      iterate
    end
    alone = body~right(1) == "/"; if alone then body = body~left(body~length - 1)
    body = body~translate("   ", "090A0D"x); tag = body~word(1); if tag == "" then return "an empty tag at character" j
    e = self~new(tag~substr(tag~lastpos(":") + 1)); e~attributes["#tag"] = tag; rest = body~substr(tag~length + 1)~strip
    do while rest \== ""
      parse var rest a "=" rest; rest = rest~strip("L"); q = rest~left(1)
      if q \== '"' & q \== "'" then return "an attribute without quotation marks at character" j
      z = rest~pos(q, 2); if z = 0 then return "an attribute has no end at character" j
      v = self~plain(rest~substr(2, z - 2)); if v == .nil then return "an entity that is not allowed at character" j
      e~attributes[a~strip] = v; rest = rest~substr(z + 1)~strip
    end
    if stack~items > 0 then stack[stack~items]~kids~append(e); else if root \== .nil then return "a second document at character" j
    if stack~items > 200 then return "nested too deep"
    if alone then do; if stack~items = 0 then root = e; end
    else stack~append(e)
  end
  if stack~items > 0 then return "the tag" stack[stack~items]~attributes["#tag"] "is never closed"
  if root == .nil then return "there is no document"
  return root
::method plain class
  use strict arg s
  if s~pos("&") = 0 then return s
  out = ""
  do while s \== ""
    parse var s a "&" b; out = out || a
    if a~length = s~length then leave
    if b~pos(";") = 0 then return .nil
    parse var b n ";" s
    select
      when n == "lt" then out = out || "<"
      when n == "gt" then out = out || ">"
      when n == "amp" then out = out || "&"
      when n == "quot" then out = out || '"'
      when n == "apos" then out = out || "'"
      when n~left(2) == "#x" then do; h = n~substr(3); if h == "" | h~length > 6 | \h~datatype("X") then return .nil; out = out || self~utf8(h~x2d); end
      when n~left(1) == "#" then do; h = n~substr(2); if h~length > 7 | \h~datatype("W") then return .nil; out = out || self~utf8(h); end
      otherwise return .nil
    end
  end
  return out
::method utf8 class
  use strict arg c
  if c < 128 then return c~d2c
  if c < 2048 then return (192 + c % 64)~d2c || (128 + c // 64)~d2c
  if c < 65536 then return (224 + c % 4096)~d2c || (128 + (c % 64) // 64)~d2c || (128 + c // 64)~d2c
  return (240 + c % 262144)~d2c || (128 + (c % 4096) // 64)~d2c || (128 + (c % 64) // 64)~d2c || (128 + c // 64)~d2c
::method all
  expose kids
  use strict arg name
  a = .array~new; do k over kids; if k~name == name then a~append(k); end
  return a
::method one
  expose kids
  use strict arg name
  do k over kids; if k~name == name then return k; end
  return .nil
::method at
  expose attributes
  use strict arg name
  if attributes~hasIndex(name) then return attributes[name]
  return ""
/* the words of <text> in it, on one line */
::method words
  t = self~one("text"); if t == .nil then return ""
  return t~text~translate("   ", "090A0D"x)~strip

/* ------------------------------------------------------------------------ */
::class RulesDmn public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-23"
/* a directory: declaration, and notes on what was not carried over */
::method convert class
  use strict arg xml, name, version
  r = .RulesXml~parse(xml)
  if \r~isA(.RulesXml) then do; d = .directory~new; d["error"] = "INVALID_ARGUMENT"; d["detail"] = "the model is not XML that can be read:" r; return d; end
  if r~name \== "definitions" then do; d = .directory~new; d["error"] = "INVALID_ARGUMENT"; d["detail"] = "not a DMN model: the document is" r~name; return d; end
  return self~new~run(r, name, version)

::method run
  expose notes types fields out given ids model
  use strict arg model, name, version
  notes = .array~new; types = .directory~new; fields = .array~new; given = .directory~new; ids = .directory~new; out = .directory~new
  out["endpoint"] = name; out["version"] = version; out["title"] = model~at("name")
  do i over model~all("itemDefinition"); types[i~at("name")] = i; end
  do i over model~all("import"); self~note("import", i~at("name"), "another model is imported: put its decisions in this one"); end
  do i over model~all("businessKnowledgeModel"); self~note("businessKnowledgeModel", i~at("name"), "functions are not supported"); end
  do i over model~all("decisionService"); self~note("decisionService", i~at("name"), "not needed: each decision is an output"); end
  do i over model~all("inputData")
    v = i~one("variable"); t = ""; if v \== .nil then t = v~at("typeRef")
    self~field(i~at("name"), t, 0)
  end
  need = .set~new
  do i over model~all("decision"); do q over i~all("informationRequirement"); x = q~one("requiredDecision"); if x \== .nil then need~put(x~at("href")~substr(x~at("href")~lastpos("#") + 1)); end; end
  outputs = .array~new; rules = .array~new; derived = .array~new; otherwise_ = .directory~new; todo = .array~new
  /* names first: a decision may be read before it is declared */
  do i over model~all("decision")
    t = i~one("decisionTable"); l = i~one("literalExpression"); id = self~id(i~at("name")); v = i~one("variable"); vt = ""; if v \== .nil then vt = v~at("typeRef")
    if t \== .nil then do
      cols = self~columns(i, t, vt); if cols == .nil then iterate
      todo~append(.array~of(i, t, id, cols))
      do c over cols
        o = .directory~new; o["name"] = c[1]; o["type"] = c[2]; if c[3]~items > 0 then o["values"] = c[3]; o["combine"] = "ANY"; if c[4] then o["list"] = .RulesSay~bool(.true)
        outputs~append(o)
        if c[5] \== .nil then otherwise_[c[1]] = c[5]
        if need~hasIndex(i~at("id")) then do
          if c[4] then do; self~note("decision", i~at("name"), "it gives a list, and a rule cannot read a list"); iterate; end
          x = .directory~new; x["name"] = c[1]; x["type"] = c[2]; x["rule"] = id; x["output"] = c[1]; derived~append(x); given[c[1]] = c[2]
        end
      end
    end
    else if l \== .nil then do
      ty = self~base(vt)
      if ty == "" then do; self~note("decision", i~at("name"), "its result has no simple type"); iterate; end
      todo~append(.array~of(i, l, id, .nil))
      o = .directory~new; o["name"] = i~at("name"); o["type"] = ty; o["combine"] = "ANY"; outputs~append(o)
      if need~hasIndex(i~at("id")) then do; x = .directory~new; x["name"] = i~at("name"); x["type"] = ty; x["rule"] = id; x["output"] = ""; derived~append(x); given[i~at("name")] = ty; end
    end
    else do
      kind = "nothing"; do k over i~kids; if wordpos(k~name, "context invocation relation list functionDefinition conditional for some every filter") > 0 then kind = k~name; end
      self~note("decision", i~at("name"), "its logic is" kind || ", and only decision tables and simple expressions are supported")
    end
  end
  do x over todo
    q = .directory~new; q["id"] = x[3]
    if x[4] == .nil then do; q["language"] = "FEEL"; q["definition"] = x[2]~words; q["output"] = x[1]~at("name"); rules~append(q); iterate; end
    text = self~table(x[1], x[2], x[4]); if text == "" then iterate
    q["language"] = "DECISION-TABLE"; q["definition"] = text; rules~append(q)
  end
  /* outputs whose rule could not be made are not promised */
  have = .set~new; do q over rules; have~put(q["id"]); end
  keep = .array~new; do x over todo; if have~hasIndex(x[3]) then do; if x[4] == .nil then keep~append(x[1]~at("name")); else do c over x[4]; keep~append(c[1]); end; end; end
  a = .array~new; do o over outputs; if keep~hasItem(o["name"]) then a~append(o); else otherwise_~remove(o["name"]); end; outputs = a
  a = .array~new; do x over derived; if have~hasIndex(x["rule"]) then a~append(x); end; derived = a
  out["fields"] = fields; out["outputs"] = outputs; out["rules"] = rules
  if derived~items > 0 then out["derived"] = derived
  if otherwise_~items > 0 then out["otherwise"] = otherwise_
  d = .directory~new; d["declaration"] = out; d["notSupported"] = notes; d["rules"] = .RulesSay~num(rules~items)
  return d

::method note private
  expose notes
  use strict arg kind, name, why
  d = .directory~new; d["what"] = kind; d["name"] = name; d["why"] = why; notes~append(d)

::method id private
  expose ids
  use strict arg name
  t = ""; do i = 1 to name~length; c = name~subchar(i); if c~datatype("A") | c == "." | c == "_" | c == "-" then t = t || c; else t = t || "_"; end
  t = t~left(min(60, t~length)); k = t; n = 1; do while ids~hasIndex(k); n = n + 1; k = t"-"n; end
  ids[k] = 1
  return k

/* one of our types, or "" */
::method base private
  expose types
  use strict arg ref, depth = 0
  t = ref~substr(ref~lastpos(":") + 1)~strip
  if types~hasIndex(ref) & depth < 8 then do; x = types[ref]~one("typeRef"); if x \== .nil & types[ref]~at("isCollection") \== "true" then return self~base(x~text~strip, depth + 1); return ""; end
  select
    when t~lower == "number" then return "NUMBER"
    when t~lower == "string" then return "STRING"
    when t~lower == "boolean" then return "BOOLEAN"
    when t~lower == "date" then return "DATE"
    otherwise return ""
  end

/* the allowed values of a type, when they are a plain list */
::method allowed private
  expose types
  use strict arg ref, type
  if \types~hasIndex(ref) then return .array~new
  x = types[ref]~one("allowedValues"); if x == .nil then return .array~new
  return self~values(x~words, type)

::method values private
  use strict arg text, type
  a = .array~new
  do c over .RulesTablePlugin~cells(self~commas(text), 1)
    v = self~literal(c[1], type); if v == .nil then return .array~new
    a~append(v)
  end
  return a
::method commas private
  use strict arg s
  q = .false; o = ""
  do i = 1 to s~length; c = s~subchar(i); if c == '"' then q = \q; if c == "," & \q then c = "|"; o = o || c; end
  return o
::method literal private
  use strict arg s, type
  if type == "STRING" & s~length > 1 & s~left(1) == '"' & s~right(1) == '"' then do; v = s~substr(2, s~length - 2); if v~pos('"') > 0 then return .nil; return v; end
  if type == "NUMBER" & s~datatype("N") then return .RulesSay~num(s)
  if type == "BOOLEAN" & (s == "true" | s == "false") then return .RulesSay~bool(s == "true")
  if type == "DATE" then do; if s~left(5) == "date(" then s = s~substr(6)~strip("T", ")")~strip~strip("B", '"'); if .RulesField~date(s) \== "" then return s; end
  return .nil

/* a field, or one for each part of a structure */
::method field private
  expose types fields given
  use strict arg name, ref, depth
  b = self~base(ref)
  if b \== "" then do
    f = .directory~new; f["name"] = name; f["type"] = b; a = self~allowed(ref, b); if a~items > 0 then f["values"] = a
    fields~append(f); given[name] = b; return
  end
  if types~hasIndex(ref) & depth < 8 then do
    t = types[ref]; parts = t~all("itemComponent")
    if t~at("isCollection") \== "true" & parts~items > 0 then do
      do p over parts; self~component(name"."p~at("name"), p, depth + 1); end
      return
    end
  end
  if ref == "" then why = "the input has no type"; else why = "the type" ref "is not a number, text, true or false, date or a structure of them"
  self~note("inputData", name, why)
::method component private
  expose fields given
  use strict arg name, p, depth
  if p~at("isCollection") == "true" then do; self~note("itemComponent", name, "it is a list"); return; end
  x = p~one("typeRef")
  if x == .nil then do; do k over p~all("itemComponent"); if depth < 8 then self~component(name"."k~at("name"), k, depth + 1); end; return; end
  n = fields~items; self~field(name, x~text~strip, depth)
  if fields~items > n then do; v = p~one("allowedValues"); if v \== .nil then do; a = self~values(v~words, given[name]); if a~items > 0 then fields[fields~items]["values"] = a; end; end

/* name, type, values, list?, default for each result of a table; .nil when not possible */
::method columns private
  expose types
  use strict arg i, t, vt
  cols = .array~new; outs = t~all("output"); policy = t~at("hitPolicy"); agg = t~at("aggregation")
  list = policy == "RULE ORDER" | policy == "OUTPUT ORDER" | (policy == "COLLECT" & agg == "")
  do n = 1 to outs~items
    o = outs[n]; name = i~at("name"); if outs~items > 1 then name = name"."o~at("name")
    ref = o~at("typeRef"); if ref == "" & outs~items = 1 then ref = vt
    ty = self~base(ref); if ty == "" then do; do r over t~all("rule"); if ty == "" & r~all("outputEntry")~items >= n then ty = self~kind(r~all("outputEntry")[n]~words); end; end
    if ty == "" & types~hasIndex(ref) then do; x = types[ref]~one("typeRef"); if x \== .nil then ty = self~base(x~text~strip); end
    if ty == "" & agg \== "" then ty = "NUMBER"
    if ty == "" then do; self~note("decision", i~at("name"), "the result" name "has no simple type"); return .nil; end
    vals = .array~new; x = o~one("outputValues"); if x \== .nil then vals = self~values(x~words, ty)
    if vals~items = 0 then vals = self~allowed(ref, ty)
    if agg \== "" then do; ty = "NUMBER"; vals = .array~new; end
    def = .nil; x = o~one("defaultOutputEntry"); if x \== .nil then def = self~literal(x~words, ty)
    /* a value of a row that is not in the list would be refused: the rows count */
    cols~append(.array~of(name, ty, vals, list, def, x))
  end
  if cols~items = 0 then do; self~note("decision", i~at("name"), "its table has no result"); return .nil; end
  return cols
::method kind private
  use strict arg s
  if s~left(1) == '"' then return "STRING"
  if s~datatype("N") then return "NUMBER"
  if s == "true" | s == "false" then return "BOOLEAN"
  if s~left(5) == "date(" then return "DATE"
  return ""

::method table private
  expose given fields
  use strict arg i, t, cols
  policy = t~at("hitPolicy"); if policy == "" then policy = "UNIQUE"
  if t~at("aggregation") \== "" then policy = policy t~at("aggregation")
  if t~at("preferredOrientation") == "CrossTable" then self~note("decision", i~at("name"), "drawn as a cross table; read as rows")
  nl = "0A"x; s = "policy" policy || nl; head = .array~new; names = .array~new
  do c over cols; names~append(c[1]); end
  if wordpos(policy~word(1), "PRIORITY OUTPUT") > 0 then do c over cols
    if c[3]~items = 0 then iterate
    a = .array~new; do v over c[3]; if c[2] == "STRING" then a~append('"' || v || '"'); else a~append(v~string); end
    s = s || "order" c[1]":" a~makeString("L", ", ") || nl
  end
  do x over t~all("input")
    e = x~one("inputExpression"); n = ""; if e \== .nil then n = e~words
    if \given~hasIndex(n) then do; self~note("decision", i~at("name"), "the input expression" n "is not a declared field or decision"); return ""; end
    head~append(n)
    /* the table's own list of input values limits a field that has none */
    v = x~one("inputValues")
    if v \== .nil then do f over fields; if f["name"] == n & \f~hasIndex("values") then do; w = self~values(v~words, given[n]); if w~items > 0 then f["values"] = w; end; end
  end
  s = s || head~makeString("L", " | ") "||" names~makeString("L", " | ") || nl
  do r over t~all("rule")
    a = .array~new; do x over r~all("inputEntry"); w = x~words; if w == "" then w = "-"; a~append(w); end
    b = .array~new; do x over r~all("outputEntry"); w = x~words
      if w == "" | w == "null" then do; self~note("decision", i~at("name"), "a row gives no value"); return ""; end
      b~append(w); end
    s = s || a~makeString("L", " | ") "||" b~makeString("L", " | ") || nl
  end
  return s
